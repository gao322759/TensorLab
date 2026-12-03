//! MATLAB-compatible `dde23` builtin (delay differential equations, constant lags).
//!
//! Bogacki-Shampine 3(2) pair with cubic-Hermite interpolation of the delayed
//! states. The step size is capped by the smallest lag so every delayed argument
//! is available before the step is taken. Documented gap: state-dependent delays
//! (`ddensd`/`ddesd`) and discontinuity break-point insertion.

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, StructValue, Tensor, Value};

use crate::builtins::common::spec::{
    BroadcastSemantics, BuiltinFusionSpec, BuiltinGpuSpec, ConstantStrategy, GpuOpKind,
    ReductionNaN, ResidencyPolicy, ShapeRequirements,
};
use crate::builtins::common::tensor;
use crate::builtins::math::ode::common::{ode_options_from_struct, parse_options};
use crate::builtins::math::optim::common::{call_function, value_to_real_vector};
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

const NAME: &str = "dde23";
const MAX_STEPS: usize = 100_000;

const INPUTS_CORE: [BuiltinParamDescriptor; 4] = [
    BuiltinParamDescriptor {
        name: "ddefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Delay ODE callback f(t, y, Z) with Z(:,j) = y(t - lags(j)).",
    },
    BuiltinParamDescriptor {
        name: "lags",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Positive constant delays.",
    },
    BuiltinParamDescriptor {
        name: "history",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "History before t0: constant vector or function of t.",
    },
    BuiltinParamDescriptor {
        name: "tspan",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Increasing solution time points.",
    },
];

const INPUTS_WITH_OPTIONS: [BuiltinParamDescriptor; 5] = [
    BuiltinParamDescriptor {
        name: "ddefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Delay ODE callback f(t, y, Z) with Z(:,j) = y(t - lags(j)).",
    },
    BuiltinParamDescriptor {
        name: "lags",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Positive constant delays.",
    },
    BuiltinParamDescriptor {
        name: "history",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "History before t0: constant vector or function of t.",
    },
    BuiltinParamDescriptor {
        name: "tspan",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Increasing solution time points.",
    },
    BuiltinParamDescriptor {
        name: "options",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional ddeset struct with tolerances and step controls.",
    },
];

const OUTPUT_SOL: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "sol",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Solution struct with fields solver, history, discont, x, y, stats and yp.",
}];

const SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "sol = dde23(ddefun, lags, history, tspan)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_SOL,
    },
    BuiltinSignatureDescriptor {
        label: "sol = dde23(ddefun, lags, history, tspan, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_SOL,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDE23.INVALID_ARGUMENT",
    identifier: Some("RunMat:dde23:InvalidArgument"),
    when: "Argument count or lags/history/tspan grammar is invalid.",
    message: "dde23: invalid argument",
};

const ERROR_NOT_POSITIVE_LAGS: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDE23.NOT_POSITIVE_LAGS",
    identifier: Some("MATLAB:dde23:NotPosLags"),
    when: "Every lag must be a positive finite scalar.",
    message: "dde23: the delays must be positive",
};

const ERROR_INVALID_INPUT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDE23.INVALID_INPUT",
    identifier: Some("RunMat:dde23:InvalidInput"),
    when: "The delay ODE cannot be integrated (callback failure or step underflow).",
    message: "dde23: integration failed",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDE23.INTERNAL",
    identifier: Some("RunMat:dde23:Internal"),
    when: "Internal output materialization fails.",
    message: "dde23: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 4] = [
    ERROR_INVALID_ARGUMENT,
    ERROR_NOT_POSITIVE_LAGS,
    ERROR_INVALID_INPUT,
    ERROR_INTERNAL,
];

pub const DDE23_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &ERRORS,
};

fn error_with_detail(
    error: &'static BuiltinErrorDescriptor,
    detail: impl AsRef<str>,
) -> RuntimeError {
    let detail = detail.as_ref();
    let message = if detail.starts_with("dde23:") {
        detail.to_string()
    } else {
        format!("{}: {}", error.message, detail)
    };
    let mut builder = build_runtime_error(message).with_builtin(NAME);
    if let Some(identifier) = error.identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

fn map_error(err: RuntimeError, fallback: &'static BuiltinErrorDescriptor) -> RuntimeError {
    if err.identifier().is_some() {
        err
    } else {
        error_with_detail(fallback, err.message())
    }
}

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::dde::dde23")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "dde23",
    op_kind: GpuOpKind::Custom("dde-solve"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Delay ODE integration runs on the host. Callbacks may call GPU-aware builtins.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::dde::dde23")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "dde23",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "dde23 repeatedly invokes user callbacks and terminates fusion planning.",
};

fn numeric_values(value: &Value, role: &str) -> BuiltinResult<Vec<f64>> {
    match value {
        Value::Num(v) => Ok(vec![*v]),
        Value::Int(i) => Ok(vec![i.to_f64()]),
        Value::Bool(b) => Ok(vec![if *b { 1.0 } else { 0.0 }]),
        Value::Tensor(t) => Ok(tensor::tensor_values_f64(t)),
        Value::LogicalArray(a) => Ok(a
            .data
            .iter()
            .map(|b| if *b == 0 { 0.0 } else { 1.0 })
            .collect()),
        _ => Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            format!("{role} must be numeric"),
        )),
    }
}

fn state_arg(values: &[f64], n: usize) -> BuiltinResult<Value> {
    if n == 1 {
        return Ok(Value::Num(values[0]));
    }
    Tensor::new(values.to_vec(), vec![n, 1])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))
}

enum HistorySource {
    Constant(Vec<f64>),
    Function(Value),
}

/// Evaluate the raw history at `t` without imposing a state length.
async fn raw_history(source: &HistorySource, t: f64) -> BuiltinResult<Vec<f64>> {
    match source {
        HistorySource::Constant(values) => Ok(values.clone()),
        HistorySource::Function(handle) => {
            let value = call_function(handle, vec![Value::Num(t)])
                .await
                .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
            numeric_values(&value, "history output")
        }
    }
}

async fn history_value(source: &HistorySource, t: f64, n: usize) -> BuiltinResult<Vec<f64>> {
    match source {
        HistorySource::Constant(values) => {
            if values.len() == n {
                Ok(values.clone())
            } else if values.len() == 1 {
                Ok(vec![values[0]; n])
            } else {
                Err(error_with_detail(
                    &ERROR_INVALID_ARGUMENT,
                    "constant history must match the state length",
                ))
            }
        }
        HistorySource::Function(handle) => {
            let value = call_function(handle, vec![Value::Num(t)])
                .await
                .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
            let out = numeric_values(&value, "history output")?;
            if out.len() != n {
                return Err(error_with_detail(
                    &ERROR_INVALID_INPUT,
                    format!(
                        "history must return {n} values, received {}",
                        out.len()
                    ),
                ));
            }
            Ok(out)
        }
    }
}

/// Accepted solution points with derivatives for cubic-Hermite interpolation.
struct Store {
    t: Vec<f64>,
    y: Vec<Vec<f64>>,
    f: Vec<Vec<f64>>,
}

impl Store {
    fn new(t0: f64, y0: Vec<f64>, f0: Vec<f64>) -> Self {
        Self {
            t: vec![t0],
            y: vec![y0],
            f: vec![f0],
        }
    }

    fn push(&mut self, t: f64, y: Vec<f64>, f: Vec<f64>) {
        self.t.push(t);
        self.y.push(y);
        self.f.push(f);
    }

    fn interpolate(&self, tq: f64, n: usize) -> Vec<f64> {
        let last = self.t.len() - 1;
        if tq <= self.t[0] {
            return self.y[0].clone();
        }
        if tq >= self.t[last] {
            return self.y[last].clone();
        }
        // Binary search for the bracketing interval.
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
            return self.y[lo].clone();
        }
        let s = (tq - self.t[lo]) / h;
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
}

struct DelayContext {
    n: usize,
    t0: f64,
    lags: Vec<f64>,
}

async fn eval_ddefun(
    ddefun: &Value,
    history: &HistorySource,
    store: &Store,
    context: &DelayContext,
    t: f64,
    y: &[f64],
) -> BuiltinResult<Vec<f64>> {
    let n = context.n;
    let k = context.lags.len();
    let mut z = vec![0.0; n * k];
    for (column, lag) in context.lags.iter().enumerate() {
        let tq = t - lag;
        let delayed = if tq < context.t0 {
            history_value(history, tq, n).await?
        } else {
            store.interpolate(tq, n)
        };
        for row in 0..n {
            z[row + column * n] = delayed[row];
        }
    }
    let z_arg = Tensor::new(z, vec![n, k])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let value = call_function(ddefun, vec![Value::Num(t), state_arg(y, n)?, z_arg])
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    let out = numeric_values(&value, "ddefun output")?;
    if out.len() != n {
        return Err(error_with_detail(
            &ERROR_INVALID_INPUT,
            format!("ddefun must return {n} values, received {}", out.len()),
        ));
    }
    Ok(out)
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

fn build_solution(
    history: Value,
    n: usize,
    x: Vec<f64>,
    y: Vec<f64>,
    yp: Vec<f64>,
    calls: usize,
) -> BuiltinResult<Value> {
    let nodes = x.len();
    let x_value = Tensor::new(x, vec![1, nodes])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let y_value = Tensor::new(y, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let yp_value = Tensor::new(yp, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let discont = Tensor::new(Vec::new(), vec![1, 0])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;

    let mut stats = StructValue::new();
    stats.insert("ncall", Value::Num(calls as f64));

    let mut sol = StructValue::new();
    sol.insert("solver", Value::CharArray(CharArray::new_row("dde23")));
    sol.insert("history", history);
    sol.insert("discont", discont);
    sol.insert("x", x_value);
    sol.insert("y", y_value);
    sol.insert("stats", Value::Struct(stats));
    sol.insert("yp", yp_value);
    Ok(Value::Struct(sol))
}

#[runtime_builtin(
    name = "dde23",
    category = "math/dde",
    summary = "Solve delay differential equations with constant delays (Bogacki-Shampine 3(2)).",
    keywords = "dde23,dde,delay differential,constant delay,adaptive step",
    accel = "sink",
    type_resolver(crate::builtins::math::ode::type_resolvers::ode_solution_type),
    descriptor(crate::builtins::math::dde::dde23::DDE23_DESCRIPTOR),
    builtin_path = "crate::builtins::math::dde::dde23"
)]
async fn dde23_builtin(
    ddefun: Value,
    lags: Value,
    history: Value,
    tspan: Value,
    rest: Vec<Value>,
) -> BuiltinResult<Value> {
    if rest.len() > 1 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "too many input arguments",
        ));
    }
    let options = parse_options(NAME, rest.first())
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let opts = ode_options_from_struct(NAME, options.as_ref())
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;

    let lag_values = {
        let gathered = crate::dispatcher::gather_if_needed_async(&lags)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
        value_to_real_vector(NAME, gathered)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?
    };
    if lag_values.is_empty()
        || lag_values
            .iter()
            .any(|lag| !lag.is_finite() || *lag <= 0.0)
    {
        return Err(error_with_detail(
            &ERROR_NOT_POSITIVE_LAGS,
            "the delays must be positive",
        ));
    }

    let tspan_values = {
        let gathered = crate::dispatcher::gather_if_needed_async(&tspan)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
        value_to_real_vector(NAME, gathered)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?
    };
    if tspan_values.len() < 2 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "tspan must contain at least two time points",
        ));
    }
    if tspan_values.windows(2).any(|pair| pair[1] <= pair[0]) {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "tspan must be strictly increasing",
        ));
    }

    let gathered_history = crate::dispatcher::gather_if_needed_async(&history)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let history_source = match &gathered_history {
        Value::FunctionHandle(_)
        | Value::ExternalFunctionHandle(_)
        | Value::MethodFunctionHandle(_)
        | Value::BoundFunctionHandle { .. }
        | Value::Closure(_) => HistorySource::Function(gathered_history.clone()),
        _ => HistorySource::Constant(numeric_values(&gathered_history, "history")?),
    };

    let t0 = tspan_values[0];
    let t_end = tspan_values[tspan_values.len() - 1];
    let dense_output = tspan_values.len() == 2;
    let min_lag = lag_values.iter().copied().fold(f64::INFINITY, f64::min);

    // Initial state comes from the history at t0.
    let mut y = raw_history(&history_source, t0).await?;
    if y.is_empty() {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "history must define a non-empty state",
        ));
    }
    let n = y.len();

    let context = DelayContext {
        n,
        t0,
        lags: lag_values.clone(),
    };
    let f0 = eval_ddefun(
        &ddefun,
        &history_source,
        &Store::new(t0, y.clone(), vec![0.0; n]),
        &context,
        t0,
        &y,
    )
    .await?;
    let mut store = Store::new(t0, y.clone(), f0.clone());

    let mut out_t: Vec<f64> = vec![t0];
    let mut out_y: Vec<Vec<f64>> = vec![y.clone()];
    let mut out_f: Vec<Vec<f64>> = vec![f0.clone()];

    let mut t = t0;
    let mut derivative = f0;
    let mut h = opts
        .initial_step
        .unwrap_or_else(|| ((t_end - t0).abs() * 1.0e-2).max(1.0e-6))
        .min(min_lag)
        .max(1.0e-12);
    if let Some(max_step) = opts.max_step {
        h = h.min(max_step);
    }
    let min_step = ((t_end - t0).abs().max(1.0) * 1.0e-14).max(1.0e-12);

    let mut steps = 0usize;
    let mut calls = 0usize;

    for &target in tspan_values.iter().skip(1) {
        while t_end - t > 0.0 && target - t > 0.0 {
            if steps >= MAX_STEPS {
                return Err(error_with_detail(
                    &ERROR_INVALID_INPUT,
                    "exceeded maximum step count",
                ));
            }
            let step = h.min(target - t).min(min_lag);
            if step < min_step {
                return Err(error_with_detail(
                    &ERROR_INVALID_INPUT,
                    "step size underflow",
                ));
            }

            let k1 = derivative.clone();
            let y2: Vec<f64> = (0..n).map(|i| y[i] + 0.5 * step * k1[i]).collect();
            let k2 = eval_ddefun(
                &ddefun,
                &history_source,
                &store,
                &context,
                t + 0.5 * step,
                &y2,
            )
            .await?;
            calls += 1;
            let y3: Vec<f64> = (0..n)
                .map(|i| y[i] + 0.75 * step * k2[i])
                .collect();
            let k3 = eval_ddefun(
                &ddefun,
                &history_source,
                &store,
                &context,
                t + 0.75 * step,
                &y3,
            )
            .await?;
            calls += 1;
            let y_high: Vec<f64> = (0..n)
                .map(|i| y[i] + step * (2.0 / 9.0 * k1[i] + 1.0 / 3.0 * k2[i] + 4.0 / 9.0 * k3[i]))
                .collect();
            let k4 = eval_ddefun(
                &ddefun,
                &history_source,
                &store,
                &context,
                t + step,
                &y_high,
            )
            .await?;
            calls += 1;
            let y_low: Vec<f64> = (0..n)
                .map(|i| {
                    y[i] + step
                        * (7.0 / 24.0 * k1[i]
                            + 0.25 * k2[i]
                            + 1.0 / 3.0 * k3[i]
                            + 0.125 * k4[i])
                })
                .collect();
            let err: Vec<f64> = (0..n).map(|i| y_high[i] - y_low[i]).collect();
            let norm = scaled_norm(&y, &y_high, &err, opts.rel_tol, opts.abs_tol);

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
                h = (step * scale).min(min_lag);
                if let Some(max_step) = opts.max_step {
                    h = h.min(max_step);
                }
            } else {
                let scale = (0.9 * norm.powf(-1.0 / 3.0)).clamp(0.2, 1.0);
                h = (step * scale).min(min_lag);
            }
        }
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

    build_solution(gathered_history, n, out_t, y_data, yp_data, calls)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn dde23_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = DDE23_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "sol = dde23(ddefun, lags, history, tspan)",
                "sol = dde23(ddefun, lags, history, tspan, options)",
            ]
        );
    }

    #[test]
    fn dde23_descriptor_errors_have_stable_codes() {
        let codes: Vec<&str> = DDE23_DESCRIPTOR
            .errors
            .iter()
            .map(|error| error.code)
            .collect();
        assert_eq!(
            codes,
            vec![
                "RM.DDE23.INVALID_ARGUMENT",
                "RM.DDE23.NOT_POSITIVE_LAGS",
                "RM.DDE23.INVALID_INPUT",
                "RM.DDE23.INTERNAL",
            ]
        );
    }

    #[test]
    fn store_interpolates_endpoints() {
        let store = Store::new(0.0, vec![1.0], vec![-1.0]);
        let mut store = store;
        store.push(1.0, vec![0.5], vec![-0.5]);
        assert!((store.interpolate(0.0, 1)[0] - 1.0).abs() < 1e-12);
        assert!((store.interpolate(1.0, 1)[0] - 0.5).abs() < 1e-12);
        assert!((store.interpolate(2.0, 1)[0] - 0.5).abs() < 1e-12);
    }
}
