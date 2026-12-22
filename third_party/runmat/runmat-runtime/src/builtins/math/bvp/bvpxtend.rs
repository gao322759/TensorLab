//! MATLAB-compatible `bvpxtend` builtin: build a new `solinit` from an
//! existing BVP solution on an extended mesh.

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
use crate::builtins::math::optim::common::value_to_real_vector;
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

const NAME: &str = "bvpxtend";

const INPUTS_CORE: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "sol",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "BVP solution structure.",
    },
    BuiltinParamDescriptor {
        name: "xnew",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "New mesh points for the extended solution guess.",
    },
];

const INPUTS_WITH_Y: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "sol",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "BVP solution structure.",
    },
    BuiltinParamDescriptor {
        name: "xnew",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "New mesh points for the extended solution guess.",
    },
    BuiltinParamDescriptor {
        name: "ynew",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional solution guess at xnew (n-by-numel(xnew)).",
    },
];

const OUTPUT_SOL: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "solinit",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Extended solution structure with fields solver, x, y, yp and stats.",
}];

const SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "solinit = bvpxtend(sol, xnew)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_SOL,
    },
    BuiltinSignatureDescriptor {
        label: "solinit = bvpxtend(sol, xnew, ynew)",
        inputs: &INPUTS_WITH_Y,
        outputs: &OUTPUT_SOL,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.BVPXTEND.INVALID_ARGUMENT",
    identifier: Some("RunMat:bvpxtend:InvalidArgument"),
    when: "Argument count or sol/xnew/ynew sizes are invalid.",
    message: "bvpxtend: invalid argument",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.BVPXTEND.INTERNAL",
    identifier: Some("RunMat:bvpxtend:Internal"),
    when: "Internal output materialization fails.",
    message: "bvpxtend: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 2] = [ERROR_INVALID_ARGUMENT, ERROR_INTERNAL];

pub const BVPXTEND_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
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
    let message = if detail.starts_with("bvpxtend:") {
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

fn hermite(data: &SolutionData, tq: f64) -> (Vec<f64>, Vec<f64>) {
    let n = data.n;
    let last = data.x.len() - 1;
    if tq <= data.x[0] {
        return (
            (0..n).map(|k| data.y[k]).collect(),
            vec![0.0; n],
        );
    }
    if tq >= data.x[last] {
        return (
            (0..n).map(|k| data.y[k + last * n]).collect(),
            vec![0.0; n],
        );
    }
    let mut lo = 0usize;
    let mut hi = last;
    while hi - lo > 1 {
        let mid = (lo + hi) / 2;
        if data.x[mid] <= tq {
            lo = mid;
        } else {
            hi = mid;
        }
    }
    let h = data.x[hi] - data.x[lo];
    let s = if h > 0.0 { (tq - data.x[lo]) / h } else { 0.0 };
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

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::bvp::bvpxtend")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "bvpxtend",
    op_kind: GpuOpKind::Custom("bvp-extend"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Mesh extension runs on the host.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::bvp::bvpxtend")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "bvpxtend",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "bvpxtend builds a new initial guess and never fuses.",
};

#[runtime_builtin(
    name = "bvpxtend",
    category = "math/bvp",
    summary = "Extend a BVP solution to a new mesh, producing a solinit for bvp4c/bvp5c.",
    keywords = "bvpxtend,bvp,continuation,mesh,extend",
    accel = "cpu",
    type_resolver(crate::builtins::math::ode::type_resolvers::ode_solution_type),
    descriptor(crate::builtins::math::bvp::bvpxtend::BVPXTEND_DESCRIPTOR),
    builtin_path = "crate::builtins::math::bvp::bvpxtend"
)]
async fn bvpxtend_builtin(sol: Value, xnew: Value, rest: Vec<Value>) -> BuiltinResult<Value> {
    if rest.len() > 1 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "too many input arguments",
        ));
    }
    let data = parse_solution(&sol)?;

    let gathered = crate::dispatcher::gather_if_needed_async(&xnew)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let new_points = value_to_real_vector(NAME, gathered)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    if new_points.is_empty() {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "xnew must not be empty",
        ));
    }

    let provided = if let Some(ynew) = rest.first() {
        let gathered = crate::dispatcher::gather_if_needed_async(ynew)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
        let values = value_to_real_vector(NAME, gathered)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
        if values.len() != data.n * new_points.len() {
            return Err(error_with_detail(
                &ERROR_INVALID_ARGUMENT,
                "ynew must have one column per xnew point",
            ));
        }
        Some(values)
    } else {
        None
    };

    // Sorted union of the existing mesh and the requested points.
    let mut mesh: Vec<f64> = data.x.clone();
    mesh.extend(new_points.iter().copied());
    mesh.sort_by(|a, b| a.partial_cmp(b).unwrap_or(std::cmp::Ordering::Equal));
    mesh.dedup_by(|a, b| (*a - *b).abs() <= 1.0e-14 * b.abs().max(1.0));

    let q = mesh.len();
    let n = data.n;
    let mut y_data = vec![0.0; n * q];
    let mut yp_data = vec![0.0; n * q];
    for (column, node) in mesh.iter().enumerate() {
        if let Some(values) = &provided {
            if let Some(index) = new_points
                .iter()
                .position(|point| (*point - *node).abs() <= 1.0e-14 * node.abs().max(1.0))
            {
                for k in 0..n {
                    y_data[k + column * n] = values[k + index * n];
                    yp_data[k + column * n] = 0.0;
                }
                continue;
            }
        }
        let (y, yp) = hermite(&data, *node);
        for k in 0..n {
            y_data[k + column * n] = y[k];
            yp_data[k + column * n] = yp[k];
        }
    }

    let x_value = Tensor::new(mesh, vec![1, q])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let y_value = Tensor::new(y_data, vec![n, q])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;
    let yp_value = Tensor::new(yp_data, vec![n, q])
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, message))?;

    let Value::Struct(original) = &sol else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol must be a solution structure",
        ));
    };
    let solver = original
        .fields
        .get("solver")
        .cloned()
        .unwrap_or_else(|| Value::CharArray(CharArray::new_row("bvp4c")));
    let stats = original
        .fields
        .get("stats")
        .cloned()
        .unwrap_or_else(|| Value::Struct(StructValue::new()));

    let mut solinit = StructValue::new();
    solinit.insert("solver", solver);
    solinit.insert("x", x_value);
    solinit.insert("y", y_value);
    solinit.insert("yp", yp_value);
    solinit.insert("stats", stats);
    Ok(Value::Struct(solinit))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bvpxtend_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = BVPXTEND_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "solinit = bvpxtend(sol, xnew)",
                "solinit = bvpxtend(sol, xnew, ynew)",
            ]
        );
    }

    #[test]
    fn bvpxtend_rejects_non_struct_solution() {
        let err = parse_solution(&Value::Num(1.0))
            .err()
            .expect("expected invalid sol");
        assert_eq!(err.identifier(), ERROR_INVALID_ARGUMENT.identifier);
    }

    #[test]
    fn bvpxtend_descriptor_errors_have_stable_codes() {
        let codes: Vec<&str> = BVPXTEND_DESCRIPTOR
            .errors
            .iter()
            .map(|error| error.code)
            .collect();
        assert_eq!(
            codes,
            vec!["RM.BVPXTEND.INVALID_ARGUMENT", "RM.BVPXTEND.INTERNAL"]
        );
    }
}
