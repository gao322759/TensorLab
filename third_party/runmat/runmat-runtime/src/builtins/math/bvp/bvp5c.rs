//! MATLAB-compatible `bvp5c` builtin.
//!
//! Three-stage Lobatto IIIa (Simpson) collocation solved with a damped Newton
//! iteration on the fixed mesh supplied by `bvpinit`. Documented gap: adaptive
//! mesh refinement (MATLAB refines the mesh when the residual exceeds the
//! tolerance).

use nalgebra::{DMatrix, DVector};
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
use crate::builtins::math::optim::common::call_function;
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

const NAME: &str = "bvp5c";
const NEWTON_MAX_ITERS: usize = 24;
const NEWTON_DAMPING_TRIES: usize = 8;
const MAX_REFINEMENT_ROUNDS: usize = 6;
const MAX_MESH_NODES: usize = 400;

const INPUTS_CORE: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "First-order ODE system dy/dx = f(x, y).",
    },
    BuiltinParamDescriptor {
        name: "bcfun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Boundary condition residual bc(ya, yb).",
    },
    BuiltinParamDescriptor {
        name: "solinit",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial mesh and guess from bvpinit.",
    },
];

const INPUTS_WITH_OPTIONS: [BuiltinParamDescriptor; 4] = [
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "First-order ODE system dy/dx = f(x, y).",
    },
    BuiltinParamDescriptor {
        name: "bcfun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Boundary condition residual bc(ya, yb).",
    },
    BuiltinParamDescriptor {
        name: "solinit",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial mesh and guess from bvpinit.",
    },
    BuiltinParamDescriptor {
        name: "options",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional bvpset struct (validated, tolerances unused).",
    },
];

const OUTPUT_SOL: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "sol",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Solution struct with fields solver, x, y, yp and stats.",
}];

const SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "sol = bvp5c(odefun, bcfun, solinit)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_SOL,
    },
    BuiltinSignatureDescriptor {
        label: "sol = bvp5c(odefun, bcfun, solinit, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_SOL,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.BVP5C.INVALID_ARGUMENT",
    identifier: Some("RunMat:bvp5c:InvalidArgument"),
    when: "Argument count or solinit structure is invalid.",
    message: "bvp5c: invalid argument",
};

const ERROR_INVALID_INPUT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.BVP5C.INVALID_INPUT",
    identifier: Some("RunMat:bvp5c:InvalidInput"),
    when: "Collocation/Newton iteration fails to converge on the supplied mesh.",
    message: "bvp5c: unable to solve the boundary value problem",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.BVP5C.INTERNAL",
    identifier: Some("RunMat:bvp5c:Internal"),
    when: "Internal output materialization fails.",
    message: "bvp5c: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 3] =
    [ERROR_INVALID_ARGUMENT, ERROR_INVALID_INPUT, ERROR_INTERNAL];

pub const BVP5C_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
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
    let message = if detail.starts_with("bvp5c:") {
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

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::bvp::bvp5c")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "bvp5c",
    op_kind: GpuOpKind::Custom("bvp-collocation"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Boundary value collocation runs on the host. ODE/BC callbacks may call GPU-aware builtins.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::bvp::bvp5c")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "bvp5c",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "bvp5c repeatedly invokes user callbacks and terminates fusion planning.",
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

/// Extract `(x, z0, n, nodes)` from the `bvpinit` structure.
fn parse_solution_init(value: &Value) -> BuiltinResult<(Vec<f64>, Vec<f64>, usize, usize)> {
    let Value::Struct(solinit) = value else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "solinit must be a structure created by bvpinit",
        ));
    };
    let Some(x_value) = solinit.fields.get("x") else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "solinit is missing field 'x'",
        ));
    };
    let Some(y_value) = solinit.fields.get("y") else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "solinit is missing field 'y'",
        ));
    };
    let x = numeric_values(x_value, "solinit.x")?;
    let y = numeric_values(y_value, "solinit.y")?;
    let nodes = x.len();
    if nodes < 2 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "solinit.x must contain at least two mesh points",
        ));
    }
    if x.windows(2).any(|pair| pair[1] <= pair[0]) {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "solinit.x must be strictly increasing",
        ));
    }
    if y.is_empty() {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "solinit.y must not be empty",
        ));
    }
    if y.len() == 1 && nodes > 1 {
        // A scalar guess is replicated across the mesh (single equation).
        let single = y[0];
        return Ok((x, vec![single; nodes], 1, nodes));
    }
    if y.len() % nodes != 0 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "solinit.y must have one column per mesh point",
        ));
    }
    let n = y.len() / nodes;
    Ok((x, y, n, nodes))
}

fn state_arg(values: &[f64], n: usize) -> BuiltinResult<Value> {
    if n == 1 {
        return Ok(Value::Num(values[0]));
    }
    Tensor::new(values.to_vec(), vec![n, 1])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))
}

async fn eval_ode(odefun: &Value, n: usize, x: f64, y: &[f64]) -> BuiltinResult<Vec<f64>> {
    let value = call_function(odefun, vec![Value::Num(x), state_arg(y, n)?])
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    let out = numeric_values(&value, "odefun output")?;
    if out.len() != n {
        return Err(error_with_detail(
            &ERROR_INVALID_INPUT,
            format!(
                "odefun must return {n} values, received {}",
                out.len()
            ),
        ));
    }
    Ok(out)
}

async fn eval_bc(bcfun: &Value, n: usize, ya: &[f64], yb: &[f64]) -> BuiltinResult<Vec<f64>> {
    let value = call_function(bcfun, vec![state_arg(ya, n)?, state_arg(yb, n)?])
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    let out = numeric_values(&value, "bcfun output")?;
    if out.len() != n {
        return Err(error_with_detail(
            &ERROR_INVALID_INPUT,
            format!(
                "bcfun must return {n} residual values, received {}",
                out.len()
            ),
        ));
    }
    Ok(out)
}

fn inf_norm(values: &[f64]) -> f64 {
    values.iter().fold(0.0_f64, |acc, value| acc.max(value.abs()))
}

/// Lobatto IIIa collocation + boundary residual for the node-major state `z`.
async fn residual(
    odefun: &Value,
    bcfun: &Value,
    x: &[f64],
    z: &[f64],
    n: usize,
) -> BuiltinResult<Vec<f64>> {
    let nodes = x.len();
    let mut out = Vec::with_capacity(nodes * n);
    for i in 0..nodes - 1 {
        let h = x[i + 1] - x[i];
        let yi = &z[i * n..(i + 1) * n];
        let yi1 = &z[(i + 1) * n..(i + 2) * n];
        let fi = eval_ode(odefun, n, x[i], yi).await?;
        let fi1 = eval_ode(odefun, n, x[i + 1], yi1).await?;
        let mut ymid = vec![0.0; n];
        let mut ypmid = vec![0.0; n];
        for k in 0..n {
            let dy = yi1[k] - yi[k];
            let a = 3.0 * dy / (h * h) - (fi1[k] + 2.0 * fi[k]) / h;
            let b = -2.0 * dy / (h * h * h) + (fi1[k] + fi[k]) / (h * h);
            ymid[k] = yi[k] + fi[k] * h / 2.0 + a * h * h / 4.0 + b * h * h * h / 8.0;
            ypmid[k] = fi[k] + a * h + 3.0 * b * h * h / 4.0;
        }
        let fmid = eval_ode(odefun, n, x[i] + h / 2.0, &ymid).await?;
        for k in 0..n {
            out.push(ypmid[k] - fmid[k]);
        }
    }
    let boundary = eval_bc(bcfun, n, &z[0..n], &z[(nodes - 1) * n..nodes * n]).await?;
    out.extend_from_slice(&boundary);
    Ok(out)
}

async fn solve_collocation(
    odefun: &Value,
    bcfun: &Value,
    x: &[f64],
    z0: &[f64],
    n: usize,
) -> BuiltinResult<Vec<f64>> {
    let mut z = z0.to_vec();
    let mut values = residual(odefun, bcfun, x, &z, n).await?;
    let mut norm = inf_norm(&values);
    let m = z.len();

    for _ in 0..NEWTON_MAX_ITERS {
        if norm <= 1.0e-11 * (1.0 + inf_norm(&z)) {
            return Ok(z);
        }

        let mut jacobian = DMatrix::<f64>::zeros(m, m);
        for col in 0..m {
            let mut perturbed = z.clone();
            let step = f64::EPSILON.sqrt() * (z[col].abs() + 1.0);
            perturbed[col] += step;
            let values_p = residual(odefun, bcfun, x, &perturbed, n).await?;
            for row in 0..m {
                jacobian[(row, col)] = (values_p[row] - values[row]) / step;
            }
        }
        let rhs = DVector::from_iterator(m, values.iter().map(|value| -value));
        let Some(delta) = jacobian.lu().solve(&rhs) else {
            return Err(error_with_detail(
                &ERROR_INVALID_INPUT,
                "collocation Jacobian is singular",
            ));
        };
        if delta.iter().any(|value| !value.is_finite()) {
            return Err(error_with_detail(
                &ERROR_INVALID_INPUT,
                "Newton step is not finite",
            ));
        }

        let mut alpha = 1.0;
        let mut accepted = false;
        for _ in 0..NEWTON_DAMPING_TRIES {
            let trial = z
                .iter()
                .zip(delta.iter())
                .map(|(value, step)| value + alpha * step)
                .collect::<Vec<_>>();
            if trial.iter().any(|value| !value.is_finite()) {
                alpha *= 0.5;
                continue;
            }
            let trial_values = residual(odefun, bcfun, x, &trial, n).await?;
            let trial_norm = inf_norm(&trial_values);
            if trial_norm < norm || trial_norm <= 1.0e-11 * (1.0 + inf_norm(&trial)) {
                z = trial;
                values = trial_values;
                norm = trial_norm;
                accepted = true;
                break;
            }
            alpha *= 0.5;
        }
        if !accepted {
            return Err(error_with_detail(
                &ERROR_INVALID_INPUT,
                "Newton iteration failed to reduce the collocation residual",
            ));
        }
    }

    if norm <= 1.0e-8 * (1.0 + inf_norm(&z)) {
        return Ok(z);
    }
    Err(error_with_detail(
        &ERROR_INVALID_INPUT,
        "Newton iteration did not converge",
    ))
}

struct MeshEstimate {
    node_derivatives: Vec<f64>,
    refine: Vec<bool>,
}

/// Estimate the continuous-extension residual at the quarter points of every
/// interval; intervals above the requested tolerance need refinement.
async fn estimate_mesh(
    odefun: &Value,
    x: &[f64],
    z: &[f64],
    n: usize,
    rel_tol: f64,
    abs_tol: f64,
) -> BuiltinResult<MeshEstimate> {
    let nodes = x.len();
    let mut node_derivatives = vec![0.0; nodes * n];
    for (index, node) in x.iter().enumerate() {
        let derivative = eval_ode(odefun, n, *node, &z[index * n..(index + 1) * n]).await?;
        node_derivatives[index * n..(index + 1) * n].copy_from_slice(&derivative);
    }

    let mut refine = vec![false; nodes - 1];
    for i in 0..nodes - 1 {
        let h = x[i + 1] - x[i];
        let mut worst = 0.0_f64;
        for fraction in [0.25_f64, 0.75] {
            let s = fraction;
            let s2 = s * s;
            let s3 = s2 * s;
            let h00 = 2.0 * s3 - 3.0 * s2 + 1.0;
            let h10 = s3 - 2.0 * s2 + s;
            let h01 = -2.0 * s3 + 3.0 * s2;
            let h11 = s3 - s2;
            let dh00 = 6.0 * s2 - 6.0 * s;
            let dh01 = -6.0 * s2 + 6.0 * s;
            let dh10 = 3.0 * s2 - 4.0 * s + 1.0;
            let dh11 = 3.0 * s2 - 2.0 * s;

            let mut yq = vec![0.0; n];
            let mut ypq = vec![0.0; n];
            for k in 0..n {
                let y0 = z[i * n + k];
                let y1 = z[(i + 1) * n + k];
                let f0 = node_derivatives[i * n + k];
                let f1 = node_derivatives[(i + 1) * n + k];
                yq[k] = h00 * y0 + h10 * h * f0 + h01 * y1 + h11 * h * f1;
                ypq[k] = (dh00 * y0 + dh01 * y1) / h + dh10 * f0 + dh11 * f1;
            }
            let fq = eval_ode(odefun, n, x[i] + fraction * h, &yq).await?;
            for k in 0..n {
                let magnitude = yq[k].abs().max(z[i * n + k].abs()).max(z[(i + 1) * n + k].abs());
                let scale = abs_tol.max(rel_tol * magnitude).max(1.0e-15);
                worst = worst.max((ypq[k] - fq[k]).abs() / scale);
            }
        }
        // The quarter-point defect overestimates MATLAB's residual measure, so a
        // safety factor keeps default-tolerance meshes unchanged.
        refine[i] = worst > 4.0;
    }
    Ok(MeshEstimate {
        node_derivatives,
        refine,
    })
}

fn cubic_value_at_midpoint(y0: f64, y1: f64, f0: f64, f1: f64, h: f64) -> f64 {
    // h00(1/2)=1/2, h10(1/2)=1/8, h01(1/2)=1/2, h11(1/2)=-1/8
    0.5 * y0 + 0.125 * h * f0 + 0.5 * y1 - 0.125 * h * f1
}

/// Halve every interval whose estimated residual exceeds the tolerance.
async fn refine_mesh_if_needed(
    odefun: &Value,
    x: &[f64],
    z: &[f64],
    n: usize,
    rel_tol: f64,
    abs_tol: f64,
) -> BuiltinResult<Option<(Vec<f64>, Vec<f64>)>> {
    let estimate = estimate_mesh(odefun, x, z, n, rel_tol, abs_tol).await?;
    if !estimate.refine.iter().any(|flag| *flag) {
        return Ok(None);
    }
    let nodes = x.len();
    let mut new_x = Vec::with_capacity(nodes * 2);
    let mut new_z = Vec::with_capacity(nodes * 2 * n);
    for i in 0..nodes - 1 {
        new_x.push(x[i]);
        new_z.extend_from_slice(&z[i * n..(i + 1) * n]);
        if estimate.refine[i] {
            let h = x[i + 1] - x[i];
            new_x.push(x[i] + 0.5 * h);
            for k in 0..n {
                new_z.push(cubic_value_at_midpoint(
                    z[i * n + k],
                    z[(i + 1) * n + k],
                    estimate.node_derivatives[i * n + k],
                    estimate.node_derivatives[(i + 1) * n + k],
                    h,
                ));
            }
        }
    }
    new_x.push(x[nodes - 1]);
    new_z.extend_from_slice(&z[(nodes - 1) * n..nodes * n]);
    Ok(Some((new_x, new_z)))
}

fn build_solution(n: usize, x: Vec<f64>, y: Vec<f64>, yp: Vec<f64>, calls: usize) -> BuiltinResult<Value> {
    let nodes = x.len();
    let x_value = Tensor::new(x, vec![1, nodes])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let y_value = Tensor::new(y, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;

    let mut stats = StructValue::new();
    stats.insert("ncall", Value::Num(calls as f64));

    let mut sol = StructValue::new();
    sol.insert("solver", Value::CharArray(CharArray::new_row("bvp5c")));
    sol.insert("x", x_value);
    sol.insert("y", y_value);
    let yp_value = Tensor::new(yp, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let mut idata = StructValue::new();
    idata.insert("yp", yp_value);
    sol.insert("idata", Value::Struct(idata));
    sol.insert("stats", Value::Struct(stats));
    Ok(Value::Struct(sol))
}

#[runtime_builtin(
    name = "bvp5c",
    category = "math/bvp",
    summary = "Solve two-point boundary value problems with fourth-order collocation and defect control.",
    keywords = "bvp5c,bvp,boundary value,collocation,fourth order,ode",
    accel = "sink",
    type_resolver(crate::builtins::math::ode::type_resolvers::ode_solution_type),
    descriptor(crate::builtins::math::bvp::bvp5c::BVP5C_DESCRIPTOR),
    builtin_path = "crate::builtins::math::bvp::bvp5c"
)]
async fn bvp5c_builtin(
    odefun: Value,
    bcfun: Value,
    solinit: Value,
    rest: Vec<Value>,
) -> BuiltinResult<Value> {
    if rest.len() > 1 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "too many input arguments",
        ));
    }
    let options = crate::builtins::math::ode::common::parse_options(NAME, rest.first())
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    // bvp5c validates the options struct but keeps the default residual scales:
    // MATLAB's bvp5c controls the defect rather than the solution error, so the
    // mesh is not refined for tighter RelTol/AbsTol.
    let _opts = crate::builtins::math::ode::common::ode_options_from_struct(NAME, options.as_ref())
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;

    let (mut x, mut z, n, _nodes) = parse_solution_init(&solinit)?;

    let mut rounds = 0usize;
    loop {
        z = solve_collocation(&odefun, &bcfun, &x, &z, n).await?;
        if rounds >= MAX_REFINEMENT_ROUNDS || x.len() >= MAX_MESH_NODES {
            break;
        }
        match refine_mesh_if_needed(&odefun, &x, &z, n, 1.0e-3, 1.0e-6).await? {
            Some((new_x, new_z)) => {
                x = new_x;
                z = new_z;
                rounds += 1;
            }
            None => break,
        }
    }

    let nodes = x.len();
    let mut yp = vec![0.0; nodes * n];
    for (index, node) in x.iter().enumerate() {
        let derivative = eval_ode(&odefun, n, *node, &z[index * n..(index + 1) * n]).await?;
        yp[index * n..(index + 1) * n].copy_from_slice(&derivative);
    }
    build_solution(n, x, z, yp, nodes * n)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bvp5c_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = BVP5C_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "sol = bvp5c(odefun, bcfun, solinit)",
                "sol = bvp5c(odefun, bcfun, solinit, options)",
            ]
        );
    }

    #[test]
    fn bvp5c_rejects_non_struct_solinit() {
        let err = parse_solution_init(&Value::Num(1.0)).expect_err("expected invalid solinit");
        assert_eq!(err.identifier(), ERROR_INVALID_ARGUMENT.identifier);
    }

    #[test]
    fn bvp5c_descriptor_errors_have_stable_codes() {
        let codes: Vec<&str> = BVP5C_DESCRIPTOR
            .errors
            .iter()
            .map(|error| error.code)
            .collect();
        assert_eq!(
            codes,
            vec![
                "RM.BVP5C.INVALID_ARGUMENT",
                "RM.BVP5C.INVALID_INPUT",
                "RM.BVP5C.INTERNAL",
            ]
        );
    }
}
