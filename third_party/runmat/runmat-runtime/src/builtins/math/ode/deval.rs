//! MATLAB-compatible `deval` builtin (evaluate ODE/BVP solution structures).

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{StructValue, Tensor, Value};

use crate::builtins::common::spec::{
    BroadcastSemantics, BuiltinFusionSpec, BuiltinGpuSpec, ConstantStrategy, GpuOpKind,
    ReductionNaN, ResidencyPolicy, ShapeRequirements,
};
use crate::builtins::common::tensor;
use crate::builtins::math::optim::common::value_to_real_vector;
use crate::{build_runtime_error, output_count, BuiltinResult, RuntimeError};

const NAME: &str = "deval";

const INPUTS_CORE: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "sol",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution structure returned by an ODE/BVP solver.",
    },
    BuiltinParamDescriptor {
        name: "xint",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Query points inside the solution interval.",
    },
];

const INPUTS_WITH_INDEX: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "sol",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution structure returned by an ODE/BVP solver.",
    },
    BuiltinParamDescriptor {
        name: "xint",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Query points inside the solution interval.",
    },
    BuiltinParamDescriptor {
        name: "idx",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution component index (1-based).",
    },
];

const OUTPUT_Y: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "y",
    ty: BuiltinParamType::NumericArray,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Interpolated solution values.",
}];

const OUTPUT_Y_YP: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "y",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Interpolated solution values.",
    },
    BuiltinParamDescriptor {
        name: "yp",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Interpolated solution derivatives.",
    },
];

const SIGNATURES: [BuiltinSignatureDescriptor; 3] = [
    BuiltinSignatureDescriptor {
        label: "y = deval(sol, xint)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_Y,
    },
    BuiltinSignatureDescriptor {
        label: "y = deval(sol, xint, idx)",
        inputs: &INPUTS_WITH_INDEX,
        outputs: &OUTPUT_Y,
    },
    BuiltinSignatureDescriptor {
        label: "[y, yp] = deval(sol, xint)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_Y_YP,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DEVAL.INVALID_ARGUMENT",
    identifier: Some("RunMat:deval:InvalidArgument"),
    when: "Argument count or sol structure grammar is invalid.",
    message: "deval: invalid argument",
};

const ERROR_OUTSIDE_INTERVAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DEVAL.OUTSIDE_INTERVAL",
    identifier: Some("MATLAB:deval:SolOutsideInterval"),
    when: "A query point lies outside [sol.x(1), sol.x(end)].",
    message: "deval: solution is defined only on the interval of the solution structure",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DEVAL.INTERNAL",
    identifier: Some("RunMat:deval:Internal"),
    when: "Internal output materialization fails.",
    message: "deval: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 3] =
    [ERROR_INVALID_ARGUMENT, ERROR_OUTSIDE_INTERVAL, ERROR_INTERNAL];

pub const DEVAL_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &SIGNATURES,
    output_mode: BuiltinOutputMode::ByRequestedOutputCount,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &ERRORS,
};

fn error_with_detail(
    error: &'static BuiltinErrorDescriptor,
    detail: impl AsRef<str>,
) -> RuntimeError {
    let detail = detail.as_ref();
    let message = if detail.starts_with("deval:") {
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

fn numeric_values(value: &Value) -> Option<Vec<f64>> {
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

struct SolutionData {
    x: Vec<f64>,
    y: Vec<f64>,
    yp: Vec<f64>,
    n: usize,
}

fn solution_derivatives(sol: &StructValue) -> Option<&Value> {
    if let Some(value) = sol.fields.get("yp") {
        return Some(value);
    }
    if let Some(Value::Struct(idata)) = sol.fields.get("idata") {
        return idata.fields.get("yp");
    }
    None
}

fn parse_solution(value: &Value) -> BuiltinResult<SolutionData> {
    let Value::Struct(sol) = value else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol must be a solution structure",
        ));
    };
    let x_values = sol
        .fields
        .get("x")
        .and_then(numeric_values)
        .ok_or_else(|| error_with_detail(&ERROR_INVALID_ARGUMENT, "sol is missing field 'x'"))?;
    let y_values = sol
        .fields
        .get("y")
        .and_then(numeric_values)
        .ok_or_else(|| error_with_detail(&ERROR_INVALID_ARGUMENT, "sol is missing field 'y'"))?;
    let m = x_values.len();
    if m < 2 || y_values.is_empty() || y_values.len() % m != 0 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol.x and sol.y sizes are inconsistent",
        ));
    }
    let n = y_values.len() / m;
    let yp_values = solution_derivatives(sol)
        .and_then(numeric_values)
        .filter(|values| values.len() == n * m)
        .ok_or_else(|| {
            error_with_detail(
                &ERROR_INVALID_ARGUMENT,
                "sol does not store derivatives required for interpolation",
            )
        })?;
    Ok(SolutionData {
        x: x_values,
        y: y_values,
        yp: yp_values,
        n,
    })
}

fn bracket(x: &[f64], tq: f64) -> (usize, usize, f64) {
    let m = x.len();
    if tq <= x[0] {
        return (0, 1, 0.0);
    }
    if tq >= x[m - 1] {
        return (m - 2, m - 1, 1.0);
    }
    let mut lo = 0usize;
    let mut hi = m - 1;
    while hi - lo > 1 {
        let mid = (lo + hi) / 2;
        if x[mid] <= tq {
            lo = mid;
        } else {
            hi = mid;
        }
    }
    let h = x[hi] - x[lo];
    (lo, hi, if h > 0.0 { (tq - x[lo]) / h } else { 0.0 })
}

fn evaluate(data: &SolutionData, tq: f64) -> (Vec<f64>, Vec<f64>) {
    let n = data.n;
    if tq <= data.x[0] {
        let mut yp = vec![0.0; n];
        let mut y = vec![0.0; n];
        for k in 0..n {
            y[k] = data.y[k];
            yp[k] = data.yp[k];
        }
        return (y, yp);
    }
    let last = data.x.len() - 1;
    if tq >= data.x[last] {
        let mut y = vec![0.0; n];
        let mut yp = vec![0.0; n];
        for k in 0..n {
            y[k] = data.y[k + last * n];
            yp[k] = data.yp[k + last * n];
        }
        return (y, yp);
    }
    let (lo, hi, s) = bracket(&data.x, tq);
    let h = data.x[hi] - data.x[lo];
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
    let mut y = vec![0.0; n];
    let mut yp = vec![0.0; n];
    for k in 0..n {
        let y0 = data.y[k + lo * n];
        let y1 = data.y[k + hi * n];
        let f0 = data.yp[k + lo * n];
        let f1 = data.yp[k + hi * n];
        y[k] = h00 * y0 + h10 * h * f0 + h01 * y1 + h11 * h * f1;
        yp[k] = (dh00 * y0 + dh01 * y1) / h + dh10 * f0 + dh11 * f1;
    }
    (y, yp)
}

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::ode::deval")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "deval",
    op_kind: GpuOpKind::Custom("ode-solution-eval"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Solution interpolation runs on the host.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::ode::deval")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "deval",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "deval evaluates a stored solution structure and never fuses.",
};

#[runtime_builtin(
    name = "deval",
    category = "math/ode",
    summary = "Evaluate the solution of an ODE/BVP solver at requested points.",
    keywords = "deval,interpolate,solution,ode,bvp",
    accel = "cpu",
    type_resolver(crate::builtins::math::ode::type_resolvers::ode_solution_type),
    descriptor(crate::builtins::math::ode::deval::DEVAL_DESCRIPTOR),
    builtin_path = "crate::builtins::math::ode::deval"
)]
async fn deval_builtin(sol: Value, xint: Value, rest: Vec<Value>) -> BuiltinResult<Value> {
    if rest.len() > 1 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "too many input arguments",
        ));
    }
    let data = parse_solution(&sol)?;

    let gathered = crate::dispatcher::gather_if_needed_async(&xint)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let query = value_to_real_vector(NAME, gathered)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    if query.is_empty() {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "xint must not be empty",
        ));
    }

    let index = if let Some(component) = rest.first() {
        let gathered = crate::dispatcher::gather_if_needed_async(component)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
        let values = value_to_real_vector(NAME, gathered)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
        if values.len() != 1 {
            return Err(error_with_detail(
                &ERROR_INVALID_ARGUMENT,
                "idx must be a scalar component index",
            ));
        }
        let idx = values[0];
        if idx < 1.0 || idx > data.n as f64 || idx.fract() != 0.0 {
            return Err(error_with_detail(
                &ERROR_INVALID_ARGUMENT,
                "idx is outside the solution components",
            ));
        }
        Some(idx as usize - 1)
    } else {
        None
    };

    let lo = data.x[0];
    let hi = data.x[data.x.len() - 1];
    if query.iter().any(|tq| *tq < lo || *tq > hi) {
        return Err(error_with_detail(
            &ERROR_OUTSIDE_INTERVAL,
            "query points must lie inside the solution interval",
        ));
    }

    let q = query.len();
    let rows = index.map_or(data.n, |_| 1);
    let mut y_data = vec![0.0; rows * q];
    let mut yp_data = vec![0.0; rows * q];
    for (column, tq) in query.iter().enumerate() {
        let (y, yp) = evaluate(&data, *tq);
        match index {
            Some(k) => {
                y_data[column] = y[k];
                yp_data[column] = yp[k];
            }
            None => {
                for k in 0..data.n {
                    y_data[k + column * data.n] = y[k];
                    yp_data[k + column * data.n] = yp[k];
                }
            }
        }
    }

    let shape = if index.is_some() {
        vec![1, q]
    } else if q == 1 {
        vec![data.n, 1]
    } else {
        vec![data.n, q]
    };
    let y_value = Tensor::new(y_data, shape.clone())
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let yp_value = Tensor::new(yp_data, shape)
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;

    if let Some(count) = output_count::current_output_count() {
        if count == 0 {
            return Ok(Value::OutputList(Vec::new()));
        }
        if count == 1 {
            return Ok(Value::OutputList(vec![y_value]));
        }
        return Ok(Value::OutputList(vec![y_value, yp_value]));
    }
    Ok(y_value)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn deval_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = DEVAL_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "y = deval(sol, xint)",
                "y = deval(sol, xint, idx)",
                "[y, yp] = deval(sol, xint)",
            ]
        );
    }

    #[test]
    fn deval_rejects_non_struct_solution() {
        let err = parse_solution(&Value::Num(1.0))
            .err()
            .expect("expected invalid sol");
        assert_eq!(err.identifier(), ERROR_INVALID_ARGUMENT.identifier);
    }

    #[test]
    fn deval_descriptor_errors_have_stable_codes() {
        let codes: Vec<&str> = DEVAL_DESCRIPTOR
            .errors
            .iter()
            .map(|error| error.code)
            .collect();
        assert_eq!(
            codes,
            vec![
                "RM.DEVAL.INVALID_ARGUMENT",
                "RM.DEVAL.OUTSIDE_INTERVAL",
                "RM.DEVAL.INTERNAL",
            ]
        );
    }
}
