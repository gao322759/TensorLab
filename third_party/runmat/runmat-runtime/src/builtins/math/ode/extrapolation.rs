//! High-order steppers for `ode78` and `ode89`.
//!
//! MATLAB's `ode78`/`ode89` are Verner 7(8) and 8(9) pairs. Following the
//! clean-room rule we do not copy those tableaux; instead we use the textbook
//! Richardson-extrapolation construction: classical RK4 is applied with the
//! substep sequence 1, 2, 4, 8 (and 16) and the leading error terms in
//! `h^5, h^6, h^7` are eliminated. Three eliminations leave a local error
//! `O(h^8)` (7th-order global accuracy, used by `ode78`); four eliminations
//! leave `O(h^9)` (8th-order global accuracy, used by `ode89`).

use runmat_value::Value;

use crate::builtins::math::ode::common::{eval_rhs, OdeInput};
use crate::BuiltinResult;

/// Take one extrapolated step of size `h`.
///
/// `levels` is the number of Richardson eliminations: 3 for a 7th-order
/// solution, 4 for an 8th-order solution. Returns the accepted state and the
/// error estimate (difference to the previous extrapolation level).
pub(crate) async fn step_extrapolated(
    name: &str,
    function: &Value,
    t: f64,
    y: &[f64],
    h: f64,
    input: &OdeInput,
    levels: usize,
) -> BuiltinResult<(Vec<f64>, Vec<f64>)> {
    debug_assert!(levels >= 1);
    let mut column: Vec<Vec<f64>> = Vec::with_capacity(levels + 1);
    for level in 0..=levels {
        let substeps = 1usize << level;
        let step = h / substeps as f64;
        let mut state = y.to_vec();
        let mut time = t;
        for _ in 0..substeps {
            state = rk4_step(name, function, time, &state, step, input).await?;
            time += step;
        }
        column.push(state);
    }

    let mut previous_best: Vec<f64> = Vec::new();
    for elimination in 1..=levels {
        // RK4 with n substeps has a local error expansion in h^5, h^6, ...;
        // halving the substep size multiplies the h^(4+j) term by 2^-(4+j),
        // so the Neville factor is 2^(4+j)-1 with j starting at 0, i.e.
        // 2^(3+elimination)-1.
        let factor = 2f64.powi(3 + elimination as i32) - 1.0;
        previous_best = column.last().cloned().unwrap_or_default();
        let mut next = Vec::with_capacity(column.len() - 1);
        for index in 1..column.len() {
            let high = &column[index];
            let low = &column[index - 1];
            next.push(
                high.iter()
                    .zip(low.iter())
                    .map(|(hi, lo)| hi + (hi - lo) / factor)
                    .collect::<Vec<f64>>(),
            );
        }
        column = next;
    }

    let solution = column.pop().unwrap_or_else(|| y.to_vec());
    let error = solution
        .iter()
        .zip(previous_best.iter())
        .map(|(accepted, previous)| accepted - previous)
        .collect();
    Ok((solution, error))
}

async fn rk4_step(
    name: &str,
    function: &Value,
    t: f64,
    y: &[f64],
    h: f64,
    input: &OdeInput,
) -> BuiltinResult<Vec<f64>> {
    let n = y.len();
    let k1 = eval_rhs(name, function, t, y, input).await?;
    let y2: Vec<f64> = (0..n).map(|i| y[i] + 0.5 * h * k1[i]).collect();
    let k2 = eval_rhs(name, function, t + 0.5 * h, &y2, input).await?;
    let y3: Vec<f64> = (0..n).map(|i| y[i] + 0.5 * h * k2[i]).collect();
    let k3 = eval_rhs(name, function, t + 0.5 * h, &y3, input).await?;
    let y4: Vec<f64> = (0..n).map(|i| y[i] + h * k3[i]).collect();
    let k4 = eval_rhs(name, function, t + h, &y4, input).await?;
    Ok((0..n)
        .map(|i| y[i] + h / 6.0 * (k1[i] + 2.0 * k2[i] + 2.0 * k3[i] + k4[i]))
        .collect())
}
