//! Shared machinery for delay differential equations with functional delays:
//! `ddesd` (state-dependent delays) and `ddensd` (neutral DDEs).

use runmat_value::{CharArray, StructValue, Tensor, Value};

use crate::builtins::common::tensor;
use crate::builtins::math::optim::common::call_function;
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

/// Resource limits shared by the delay solvers.
pub(crate) const MAX_STEPS: usize = 100_000;

/// Which delayed quantities the right-hand side needs.
#[derive(Clone)]
pub(crate) enum DelayInput {
    Constant(Vec<f64>),
    Function(Value),
}

pub(crate) enum DelaySpec {
    /// `ddesd`: `Z(:,j) = y(t - delays(j))` with `delays = delay(t, y)`.
    State { delay: DelayInput },
    /// `ddensd`: additionally `YP(:,j) = y'(t - ypdelays(j))` with
    /// `ypdelays = ypdelay(t, y, yp)`.
    Neutral {
        delay: DelayInput,
        yp_delay: DelayInput,
    },
}

pub(crate) struct DelayErrors {
    pub builtin: &'static str,
    pub invalid_argument: Option<&'static str>,
    pub invalid_input: Option<&'static str>,
    pub invalid_delay: Option<&'static str>,
    pub internal: Option<&'static str>,
}

pub(crate) fn delay_error(
    errors: &DelayErrors,
    identifier: Option<&'static str>,
    detail: impl AsRef<str>,
) -> RuntimeError {
    let detail = detail.as_ref();
    let message = if detail.starts_with(errors.builtin) {
        detail.to_string()
    } else {
        format!("{}: {}", errors.builtin, detail)
    };
    let mut builder = build_runtime_error(message).with_builtin(errors.builtin);
    if let Some(identifier) = identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

pub(crate) fn map_delay_error(
    errors: &DelayErrors,
    err: RuntimeError,
    fallback: Option<&'static str>,
) -> RuntimeError {
    if err.identifier().is_some() {
        err
    } else {
        delay_error(errors, fallback, err.message())
    }
}

pub(crate) fn numeric_values(value: &Value) -> Option<Vec<f64>> {
    match value {
        Value::Num(v) => Some(vec![*v]),
        Value::Int(i) => Some(vec![i.to_f64()]),
        Value::Bool(b) => Some(vec![if *b { 1.0 } else { 0.0 }]),
        Value::Tensor(t) => Some(tensor::tensor_values_f64(t)),
        Value::LogicalArray(a) => Some(
            a.data
                .iter()
                .map(|b| if *b == 0 { 0.0 } else { 1.0 })
                .collect(),
        ),
        _ => None,
    }
}

pub(crate) fn state_arg(values: &[f64], n: usize) -> BuiltinResult<Value> {
    if n == 1 {
        return Ok(Value::Num(values[0]));
    }
    Tensor::new(values.to_vec(), vec![n, 1])
        .map(Value::Tensor)
        .map_err(|message| build_runtime_error(message).build())
}

pub(crate) enum HistorySource {
    Constant(Vec<f64>),
    Function(Value),
}

pub(crate) async fn raw_history(
    source: &HistorySource,
    t: f64,
    errors: &DelayErrors,
) -> BuiltinResult<Vec<f64>> {
    match source {
        HistorySource::Constant(values) => Ok(values.clone()),
        HistorySource::Function(handle) => {
            let value = call_function(handle, vec![Value::Num(t)])
                .await
                .map_err(|err| map_delay_error(errors, err, errors.invalid_input))?;
            numeric_values(&value).ok_or_else(|| {
                delay_error(errors, errors.invalid_input, "history must return numeric values")
            })
        }
    }
}

pub(crate) async fn history_value(
    source: &HistorySource,
    t: f64,
    n: usize,
    errors: &DelayErrors,
) -> BuiltinResult<Vec<f64>> {
    let values = raw_history(source, t, errors).await?;
    if values.len() == n {
        Ok(values)
    } else if values.len() == 1 {
        Ok(vec![values[0]; n])
    } else {
        Err(delay_error(
            errors,
            errors.invalid_argument,
            "constant history must match the state length",
        ))
    }
}

/// Derivative of the history at `t` (zero for constant history, central
/// difference for history functions).
pub(crate) async fn history_derivative(
    source: &HistorySource,
    t: f64,
    n: usize,
    errors: &DelayErrors,
) -> BuiltinResult<Vec<f64>> {
    match source {
        HistorySource::Constant(_) => Ok(vec![0.0; n]),
        HistorySource::Function(_) => {
            let step = 1.0e-6_f64.max(1.0e-6 * t.abs());
            let left = history_value(source, t - step, n, errors).await?;
            let right = history_value(source, t + step, n, errors).await?;
            Ok((0..n)
                .map(|i| (right[i] - left[i]) / (2.0 * step))
                .collect())
        }
    }
}

/// Accepted solution points with derivatives for cubic-Hermite interpolation.
pub(crate) struct Store {
    pub t: Vec<f64>,
    pub y: Vec<Vec<f64>>,
    pub f: Vec<Vec<f64>>,
}

impl Store {
    pub fn new(t0: f64, y0: Vec<f64>, f0: Vec<f64>) -> Self {
        Self {
            t: vec![t0],
            y: vec![y0],
            f: vec![f0],
        }
    }

    pub fn push(&mut self, t: f64, y: Vec<f64>, f: Vec<f64>) {
        self.t.push(t);
        self.y.push(y);
        self.f.push(f);
    }

    fn bracket(&self, tq: f64) -> Option<(usize, usize, f64)> {
        let last = self.t.len() - 1;
        if tq <= self.t[0] {
            return None;
        }
        if tq >= self.t[last] {
            return None;
        }
        let mut lo = 0usize;
        let mut hi = last;
        while hi - lo > 1 {
            let mid = (lo + hi) / 2;
            if self.t[mid] <= tq {
                lo = mid;
            } else {
                hi = mid;
            }
        }
        let h = self.t[hi] - self.t[lo];
        if h <= 0.0 {
            return None;
        }
        Some((lo, hi, (tq - self.t[lo]) / h))
    }

    pub fn interpolate(&self, tq: f64, n: usize) -> Vec<f64> {
        let last = self.t.len() - 1;
        let Some((lo, hi, s)) = self.bracket(tq) else {
            return if tq <= self.t[0] {
                self.y[0].clone()
            } else {
                self.y[last].clone()
            };
        };
        let h = self.t[hi] - self.t[lo];
        let s2 = s * s;
        let s3 = s2 * s;
        let h00 = 2.0 * s3 - 3.0 * s2 + 1.0;
        let h10 = s3 - 2.0 * s2 + s;
        let h01 = -2.0 * s3 + 3.0 * s2;
        let h11 = s3 - s2;
        (0..n)
            .map(|k| {
                h00 * self.y[lo][k]
                    + h10 * h * self.f[lo][k]
                    + h01 * self.y[hi][k]
                    + h11 * h * self.f[hi][k]
            })
            .collect()
    }

    /// Derivative of the cubic Hermite interpolant.
    pub fn interpolate_derivative(&self, tq: f64, n: usize) -> Vec<f64> {
        let last = self.t.len() - 1;
        let Some((lo, hi, s)) = self.bracket(tq) else {
            return if tq <= self.t[0] {
                self.f[0].clone()
            } else {
                self.f[last].clone()
            };
        };
        let h = self.t[hi] - self.t[lo];
        let s2 = s * s;
        let dh00 = 6.0 * s2 - 6.0 * s;
        let dh01 = -6.0 * s2 + 6.0 * s;
        let dh10 = 3.0 * s2 - 4.0 * s + 1.0;
        let dh11 = 3.0 * s2 - 2.0 * s;
        (0..n)
            .map(|k| {
                (dh00 * self.y[lo][k] + dh01 * self.y[hi][k]) / h
                    + dh10 * self.f[lo][k]
                    + dh11 * self.f[hi][k]
            })
            .collect()
    }
}

struct DelayedArguments {
    z: Vec<f64>,
    zp_width: usize,
    yp: Vec<f64>,
    min_delay: f64,
}

fn validate_delays(values: &[f64], strict_positive: bool, errors: &DelayErrors) -> BuiltinResult<()> {
    if values.is_empty()
        || values
            .iter()
            .any(|delay| !delay.is_finite() || *delay < 0.0 || (strict_positive && *delay == 0.0))
    {
        return Err(delay_error(
            errors,
            errors.invalid_delay,
            "delays must be positive finite scalars",
        ));
    }
    Ok(())
}

async fn delay_vector(
    input: &DelayInput,
    args: Vec<Value>,
    strict_positive: bool,
    errors: &DelayErrors,
) -> BuiltinResult<Vec<f64>> {
    if let DelayInput::Constant(delays) = input {
        validate_delays(delays, strict_positive, errors)?;
        return Ok(delays.clone());
    }
    let DelayInput::Function(handle) = input else {
        unreachable!()
    };
    let value = call_function(handle, args)
        .await
        .map_err(|err| map_delay_error(errors, err, errors.invalid_input))?;
    let values = numeric_values(&value).ok_or_else(|| {
        delay_error(
            errors,
            errors.invalid_input,
            "delay function must return numeric values",
        )
    })?;
    validate_delays(&values, strict_positive, errors)?;
    Ok(values)
}

async fn delayed_arguments(
    spec: &DelaySpec,
    history: &HistorySource,
    store: &Store,
    t0: f64,
    t: f64,
    y: &[f64],
    yp_hint: &[f64],
    n: usize,
    errors: &DelayErrors,
) -> BuiltinResult<DelayedArguments> {
    let y_arg = state_arg(y, n)?;
    let (delays, yp_delays) = match spec {
        DelaySpec::State { delay } => {
            let delays = delay_vector(delay, vec![Value::Num(t), y_arg], false, errors).await?;
            (delays, Vec::new())
        }
        DelaySpec::Neutral { delay, yp_delay } => {
            let delays = delay_vector(delay, vec![Value::Num(t), y_arg.clone()], false, errors).await?;
            let yp_delays = delay_vector(
                yp_delay,
                vec![Value::Num(t), y_arg, state_arg(yp_hint, n)?],
                true,
                errors,
            )
            .await?;
            (delays, yp_delays)
        }
    };

    let mut z = vec![0.0; n * delays.len()];
    for (column, delay) in delays.iter().enumerate() {
        let tq = t - delay;
        let delayed = if tq < t0 {
            history_value(history, tq, n, errors).await?
        } else {
            store.interpolate(tq, n)
        };
        for row in 0..n {
            z[row + column * n] = delayed[row];
        }
    }

    let mut yp = vec![0.0; n * yp_delays.len()];
    for (column, delay) in yp_delays.iter().enumerate() {
        let tq = t - delay;
        let delayed = if tq < t0 {
            history_derivative(history, tq, n, errors).await?
        } else {
            store.interpolate_derivative(tq, n)
        };
        for row in 0..n {
            yp[row + column * n] = delayed[row];
        }
    }

    let min_delay = delays
        .iter()
        .chain(yp_delays.iter())
        .copied()
        .fold(f64::INFINITY, f64::min);

    Ok(DelayedArguments {
        z,
        zp_width: delays.len(),
        yp,
        min_delay,
    })
}

struct EvalResult {
    values: Vec<f64>,
    min_delay: f64,
}

#[allow(clippy::too_many_arguments)]
async fn eval_ddefun(
    spec: &DelaySpec,
    ddefun: &Value,
    history: &HistorySource,
    store: &Store,
    t0: f64,
    t: f64,
    y: &[f64],
    yp_hint: &[f64],
    n: usize,
    errors: &DelayErrors,
) -> BuiltinResult<EvalResult> {
    let delayed =
        delayed_arguments(spec, history, store, t0, t, y, yp_hint, n, errors).await?;
    let z_arg = Tensor::new(delayed.z.clone(), vec![n, delayed.zp_width.max(1)])
        .map(Value::Tensor)
        .map_err(|message| delay_error(errors, errors.internal, message))?;

    let mut args = vec![Value::Num(t), state_arg(y, n)?, z_arg];
    if matches!(spec, DelaySpec::Neutral { .. }) {
        let width = (delayed.yp.len() / n).max(1);
        let yp_arg = Tensor::new(delayed.yp.clone(), vec![n, width])
            .map(Value::Tensor)
            .map_err(|message| delay_error(errors, errors.internal, message))?;
        args.push(yp_arg);
    }

    let value = call_function(ddefun, args)
        .await
        .map_err(|err| map_delay_error(errors, err, errors.invalid_input))?;
    let values = numeric_values(&value).ok_or_else(|| {
        delay_error(
            errors,
            errors.invalid_input,
            "ddefun must return numeric values",
        )
    })?;
    if values.len() != n {
        return Err(delay_error(
            errors,
            errors.invalid_input,
            format!("ddefun must return {n} values, received {}", values.len()),
        ));
    }
    Ok(EvalResult {
        values,
        min_delay: delayed.min_delay,
    })
}

fn scaled_norm(y: &[f64], y_next: &[f64], err: &[f64], rel_tol: f64, abs_tol: f64) -> f64 {
    let mut norm = 0.0_f64;
    for ((yn, yn1), e) in y.iter().zip(y_next.iter()).zip(err.iter()) {
        let scale = abs_tol + rel_tol * yn.abs().max(yn1.abs());
        let component = e.abs() / scale.max(1.0e-15);
        if !component.is_finite() {
            return f64::INFINITY;
        }
        norm = norm.max(component);
    }
    norm
}

pub(crate) struct SolLayout {
    pub solver: &'static str,
    pub include_discont: bool,
    pub include_ivp: bool,
}

#[allow(clippy::too_many_arguments)]
fn build_solution(
    layout: &SolLayout,
    history: Value,
    n: usize,
    x: Vec<f64>,
    y: Vec<f64>,
    yp: Vec<f64>,
    calls: usize,
    errors: &DelayErrors,
) -> BuiltinResult<Value> {
    let nodes = x.len();
    let x_value = Tensor::new(x, vec![1, nodes])
        .map(Value::Tensor)
        .map_err(|message| delay_error(errors, errors.internal, message))?;
    let y_value = Tensor::new(y, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|message| delay_error(errors, errors.internal, message))?;
    let yp_value = Tensor::new(yp, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|message| delay_error(errors, errors.internal, message))?;

    let mut stats = StructValue::new();
    stats.insert("ncall", Value::Num(calls as f64));

    let mut sol = StructValue::new();
    sol.insert("solver", Value::CharArray(CharArray::new_row(layout.solver)));
    sol.insert("history", history);
    if layout.include_discont {
        let discont = Tensor::new(Vec::new(), vec![1, 0])
            .map(Value::Tensor)
            .map_err(|message| delay_error(errors, errors.internal, message))?;
        sol.insert("discont", discont);
    }
    sol.insert("x", x_value);
    sol.insert("y", y_value);
    sol.insert("stats", Value::Struct(stats));
    sol.insert("yp", yp_value);
    if layout.include_ivp {
        sol.insert("IVP", Value::Struct(StructValue::new()));
    }
    Ok(Value::Struct(sol))
}

/// Integrate a delay differential equation with functional delays.
#[allow(clippy::too_many_arguments)]
pub(crate) async fn solve_delay(
    layout: &SolLayout,
    spec: &DelaySpec,
    ddefun: &Value,
    history_input: Value,
    history: &HistorySource,
    tspan: &[f64],
    rel_tol: f64,
    abs_tol: f64,
    initial_step: Option<f64>,
    max_step: Option<f64>,
    errors: &DelayErrors,
) -> BuiltinResult<Value> {
    let t0 = tspan[0];
    let t_end = tspan[tspan.len() - 1];
    let dense_output = tspan.len() == 2;

    let mut y = raw_history(history, t0, errors).await?;
    if y.is_empty() {
        return Err(delay_error(
            errors,
            errors.invalid_argument,
            "history must define a non-empty state",
        ));
    }
    let n = y.len();

    let mut store = Store::new(t0, y.clone(), vec![0.0; n]);
    let first = eval_ddefun(spec, ddefun, history, &store, t0, t0, &y, &vec![0.0; n], n, errors)
        .await?;
    let mut derivative = first.values;
    store.f[0] = derivative.clone();

    let mut out_t = vec![t0];
    let mut out_y = vec![y.clone()];
    let mut out_f = vec![derivative.clone()];

    let mut t = t0;
    let mut h = initial_step
        .unwrap_or_else(|| ((t_end - t0).abs() * 1.0e-2).max(1.0e-6))
        .max(1.0e-12);
    if first.min_delay.is_finite() && first.min_delay > 0.0 {
        h = h.min(first.min_delay);
    }
    if let Some(max_step) = max_step {
        h = h.min(max_step);
    }
    let min_step = ((t_end - t0).abs().max(1.0) * 1.0e-14).max(1.0e-12);

    let mut steps = 0usize;
    let mut calls = 1usize;

    for &target in tspan.iter().skip(1) {
        while target - t > min_step {
            if steps >= MAX_STEPS {
                return Err(delay_error(
                    errors,
                    errors.invalid_input,
                    "exceeded maximum step count",
                ));
            }
            let planned = h;
            let step = planned.min(target - t);
            if step < min_step {
                return Err(delay_error(errors, errors.invalid_input, "step size underflow"));
            }

            let k1 = derivative.clone();
            let y2: Vec<f64> = (0..n).map(|i| y[i] + 0.5 * step * k1[i]).collect();
            let stage2 = eval_ddefun(
                spec, ddefun, history, &store, t0, t + 0.5 * step, &y2, &k1, n, errors,
            )
            .await?;
            calls += 1;
            let k2 = stage2.values;
            let y3: Vec<f64> = (0..n).map(|i| y[i] + 0.75 * step * k2[i]).collect();
            let stage3 = eval_ddefun(
                spec, ddefun, history, &store, t0, t + 0.75 * step, &y3, &k2, n, errors,
            )
            .await?;
            calls += 1;
            let k3 = stage3.values;
            let y_high: Vec<f64> = (0..n)
                .map(|i| {
                    y[i] + step * (2.0 / 9.0 * k1[i] + 1.0 / 3.0 * k2[i] + 4.0 / 9.0 * k3[i])
                })
                .collect();
            let stage4 = eval_ddefun(
                spec,
                ddefun,
                history,
                &store,
                t0,
                t + step,
                &y_high,
                &k3,
                n,
                errors,
            )
            .await?;
            calls += 1;
            let k4 = stage4.values;
            let y_low: Vec<f64> = (0..n)
                .map(|i| {
                    y[i] + step
                        * (7.0 / 24.0 * k1[i] + 0.25 * k2[i] + 1.0 / 3.0 * k3[i] + 0.125 * k4[i])
                })
                .collect();
            let err: Vec<f64> = (0..n).map(|i| y_high[i] - y_low[i]).collect();
            let norm = scaled_norm(&y, &y_high, &err, rel_tol, abs_tol);

            if norm <= 1.0 || norm == 0.0 {
                t += step;
                y = y_high;
                derivative = k4;
                store.push(t, y.clone(), derivative.clone());
                steps += 1;
                if dense_output {
                    out_t.push(t);
                    out_y.push(y.clone());
                    out_f.push(derivative.clone());
                }
                let scale = if norm < 1.0e-12 {
                    5.0
                } else {
                    (0.9 * norm.powf(-1.0 / 3.0)).clamp(0.2, 5.0)
                };
                h = planned * scale;
                let cap = stage4.min_delay.min(stage3.min_delay).min(stage2.min_delay);
                if cap.is_finite() && cap > 0.0 {
                    h = h.min(cap);
                }
                if let Some(max_step) = max_step {
                    h = h.min(max_step);
                }
            } else {
                let scale = (0.9 * norm.powf(-1.0 / 3.0)).clamp(0.2, 1.0);
                h = planned * scale;
            }
        }
        // Snap onto the requested point so floating-point residue cannot
        // collapse the next step size.
        t = target;
        if !dense_output {
            out_t.push(t);
            out_y.push(y.clone());
            out_f.push(derivative.clone());
        }
    }

    let nodes = out_t.len();
    let mut y_data = vec![0.0; nodes * n];
    let mut yp_data = vec![0.0; nodes * n];
    for (index, (values, slopes)) in out_y.iter().zip(out_f.iter()).enumerate() {
        y_data[index * n..(index + 1) * n].copy_from_slice(values);
        yp_data[index * n..(index + 1) * n].copy_from_slice(slopes);
    }

    build_solution(
        layout, history_input, n, out_t, y_data, yp_data, calls, errors,
    )
}
