//! MATLAB-compatible `odextend` builtin.
//!
//! Extends an existing ODE solution structure past its final time by
//! re-integrating with the solver recorded in `sol.solver`.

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
use crate::builtins::math::ode::common::{
    eval_rhs, ode_options_from_struct, parse_ode_input, parse_options, prepare_ode_options,
    solve_ode, OdeMethod, OdeOptions, OdeResult,
};
use crate::builtins::math::ode::ode45::ODE_COMPATIBILITY_EXTENSIONS;
use crate::builtins::math::ode::type_resolvers::ode_solution_type;
use crate::builtins::math::optim::common::value_to_real_vector;
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

const NAME: &str = "odextend";

const INPUTS_CORE: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "sol",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution structure returned by an ODE solver.",
    },
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "ODE right-hand-side callback, or [] to reuse sol.extdata.odefun.",
    },
    BuiltinParamDescriptor {
        name: "tfinal",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Final time of the extended interval.",
    },
];

const INPUTS_WITH_Y0: [BuiltinParamDescriptor; 4] = [
    BuiltinParamDescriptor {
        name: "sol",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution structure returned by an ODE solver.",
    },
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "ODE right-hand-side callback, or [] to reuse sol.extdata.odefun.",
    },
    BuiltinParamDescriptor {
        name: "tfinal",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Final time of the extended interval.",
    },
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional state overriding the solution value at sol.x(end).",
    },
];

const INPUTS_WITH_OPTIONS: [BuiltinParamDescriptor; 5] = [
    BuiltinParamDescriptor {
        name: "sol",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution structure returned by an ODE solver.",
    },
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "ODE right-hand-side callback, or [] to reuse sol.extdata.odefun.",
    },
    BuiltinParamDescriptor {
        name: "tfinal",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Final time of the extended interval.",
    },
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional state overriding the solution value at sol.x(end).",
    },
    BuiltinParamDescriptor {
        name: "options",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional solver options for the extension.",
    },
];

const OUTPUT_SOL: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "solext",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Extended solution structure.",
}];

const SIGNATURES: [BuiltinSignatureDescriptor; 3] = [
    BuiltinSignatureDescriptor {
        label: "solext = odextend(sol, odefun, tfinal)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_SOL,
    },
    BuiltinSignatureDescriptor {
        label: "solext = odextend(sol, odefun, tfinal, y0)",
        inputs: &INPUTS_WITH_Y0,
        outputs: &OUTPUT_SOL,
    },
    BuiltinSignatureDescriptor {
        label: "solext = odextend(sol, odefun, tfinal, y0, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_SOL,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ODEXTEND.INVALID_ARGUMENT",
    identifier: Some("RunMat:odextend:InvalidArgument"),
    when: "Argument count, solution structure, or options grammar is invalid.",
    message: "odextend: invalid argument",
};

const ERROR_CANNOT_EXTEND: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ODEXTEND.CANNOT_EXTEND",
    identifier: Some("MATLAB:odextend:SolutionCannotBeExtended"),
    when: "The requested tfinal lies before the start of the existing solution.",
    message: "odextend: solution cannot be extended to the requested final time",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ODEXTEND.INTERNAL",
    identifier: Some("RunMat:odextend:Internal"),
    when: "Internal output materialization fails.",
    message: "odextend: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 3] =
    [ERROR_INVALID_ARGUMENT, ERROR_CANNOT_EXTEND, ERROR_INTERNAL];

pub const ODEXTEND_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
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
    let message = if detail.starts_with("odextend:") {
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

struct Solution {
    x: Vec<f64>,
    y: Vec<f64>,
    n: usize,
    solver: String,
    extdata: Option<StructValue>,
    stats: Option<StructValue>,
    yp: Option<Vec<f64>>,
}

fn parse_solution(sol: &Value) -> BuiltinResult<Solution> {
    let Value::Struct(fields) = sol else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol must be a solution structure",
        ));
    };
    let x_value = fields.fields.get("x").ok_or_else(|| {
        error_with_detail(&ERROR_INVALID_ARGUMENT, "sol.x is missing from the solution")
    })?;
    let Value::Tensor(x_tensor) = x_value else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol.x must be a numeric vector",
        ));
    };
    let x = tensor::tensor_values_f64(x_tensor);
    if x.len() < 2 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol.x must contain at least two points",
        ));
    }
    let y_value = fields.fields.get("y").ok_or_else(|| {
        error_with_detail(&ERROR_INVALID_ARGUMENT, "sol.y is missing from the solution")
    })?;
    let Value::Tensor(y_tensor) = y_value else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol.y must be a numeric matrix",
        ));
    };
    let nodes = x.len();
    let n = if y_tensor.shape.len() == 2 && y_tensor.shape[1] == nodes {
        y_tensor.shape[0]
    } else if y_tensor.shape.len() == 2 && y_tensor.shape[0] == 1 {
        y_tensor.shape[1]
    } else {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol.y must have one column per sol.x point",
        ));
    };
    if n == 0 || y_tensor.rows * y_tensor.cols != n * nodes {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol.y must have one column per sol.x point",
        ));
    }
    let solver = match fields.fields.get("solver") {
        Some(Value::CharArray(chars)) => chars.row_string().unwrap_or_default(),
        _ => String::new(),
    };
    if solver.is_empty() {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "sol.solver is missing from the solution",
        ));
    }
    let extdata = match fields.fields.get("extdata") {
        Some(Value::Struct(ext)) => Some(ext.clone()),
        _ => None,
    };
    let stats = match fields.fields.get("stats") {
        Some(Value::Struct(stats)) => Some(stats.clone()),
        _ => None,
    };
    let yp = match fields.fields.get("idata") {
        Some(Value::Struct(idata)) => match idata.fields.get("yp") {
            Some(Value::Tensor(yp_tensor)) if yp_tensor.rows * yp_tensor.cols == n * nodes => {
                Some(tensor::tensor_values_f64(yp_tensor))
            }
            _ => None,
        },
        _ => None,
    };
    Ok(Solution {
        x,
        y: tensor::tensor_values_f64(y_tensor),
        n,
        solver,
        extdata,
        stats,
        yp,
    })
}

fn is_empty_value(value: &Value) -> bool {
    match value {
        Value::Tensor(tensor) => tensor.rows * tensor.cols == 0,
        Value::Cell(cells) => cells.data.is_empty(),
        _ => false,
    }
}

fn stat_field(stats: Option<&StructValue>, field: &str) -> f64 {
    match stats.and_then(|stats| stats.fields.get(field)) {
        Some(Value::Num(value)) => *value,
        Some(Value::Int(value)) => value.to_f64(),
        _ => 0.0,
    }
}

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::ode::odextend")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "odextend",
    op_kind: GpuOpKind::Custom("ode-solve"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Solution extension integrates on the host.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::ode::odextend")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "odextend",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "Solution extension invokes user callbacks and never fuses.",
};

#[runtime_builtin(
    name = "odextend",
    category = "math/ode",
    summary = "Extend an ODE solution structure to a new final time.",
    keywords = "odextend,ode,continuation,extend solution",
    accel = "sink",
    type_resolver(ode_solution_type),
    descriptor(crate::builtins::math::ode::odextend::ODEXTEND_DESCRIPTOR),
    builtin_path = "crate::builtins::math::ode::odextend"
)]
async fn odextend_builtin(
    sol: Value,
    odefun: Value,
    tfinal: Value,
    rest: Vec<Value>,
) -> BuiltinResult<Value> {
    if rest.len() > 2 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "too many input arguments",
        ));
    }
    let data = parse_solution(&sol)?;
    let method = OdeMethod::from_solver_name(&data.solver).ok_or_else(|| {
        error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            format!("solver '{}' is not supported", data.solver),
        )
    })?;

    let gathered = crate::dispatcher::gather_if_needed_async(&tfinal)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let targets = value_to_real_vector(NAME, gathered)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    if targets.len() != 1 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "tfinal must be a scalar",
        ));
    }
    let tfinal = targets[0];
    if !tfinal.is_finite() {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "tfinal must be finite",
        ));
    }

    let start = data.x[0];
    let end = data.x[data.x.len() - 1];
    // MATLAB warns and returns the original solution when tfinal is already
    // covered; a target before the start of the solution is an error.
    if tfinal <= end {
        if tfinal < start {
            return Err(error_with_detail(
                &ERROR_CANNOT_EXTEND,
                format!(
                    "solution on [{start}, {end}] cannot be extended to {tfinal}"
                ),
            ));
        }
        return Ok(sol);
    }

    // Right-hand side: explicit argument, otherwise the stored callback.
    let stored_odefun = data
        .extdata
        .as_ref()
        .and_then(|ext| ext.fields.get("odefun"))
        .cloned();
    let function = if is_empty_value(&odefun) {
        stored_odefun.clone().ok_or_else(|| {
            error_with_detail(
                &ERROR_INVALID_ARGUMENT,
                "odefun is empty and sol.extdata.odefun is unavailable",
            )
        })?
    } else {
        odefun.clone()
    };

    // Optional state override at the end of the existing solution.
    let mut state: Vec<f64> = (0..data.n)
        .map(|component| data.y[component + (data.x.len() - 1) * data.n])
        .collect();
    if let Some(y0) = rest.first() {
        if !is_empty_value(y0) {
            let gathered = crate::dispatcher::gather_if_needed_async(y0)
                .await
                .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
            let values = value_to_real_vector(NAME, gathered)
                .await
                .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
            if values.len() != data.n {
                return Err(error_with_detail(
                    &ERROR_INVALID_ARGUMENT,
                    "y0 length must match the solution state length",
                ));
            }
            state = values;
        }
    }

    // Options: explicit argument, then the stored struct, then defaults.
    let explicit_options = match rest.get(1) {
        Some(value) => parse_options(NAME, Some(value))
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?,
        None => None,
    };
    let stored_options = data
        .extdata
        .as_ref()
        .and_then(|ext| ext.fields.get("options"))
        .and_then(|value| match value {
            Value::Struct(options) => Some(options.clone()),
            _ => None,
        });
    let options = match explicit_options.or(stored_options) {
        Some(options) => prepare_ode_options(NAME, Some(options), ODE_COMPATIBILITY_EXTENSIONS)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?,
        None => None,
    };
    let opts: OdeOptions = ode_options_from_struct(NAME, options.as_ref())
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;

    let span = Tensor::new(vec![end, tfinal], vec![1, 2])
        .map(Value::Tensor)
        .map_err(|e| error_with_detail(&ERROR_INTERNAL, e.to_string()))?;
    let y0_value = if data.n == 1 {
        Value::Num(state[0])
    } else {
        Tensor::new(state.clone(), vec![data.n, 1])
            .map(Value::Tensor)
            .map_err(|e| error_with_detail(&ERROR_INTERNAL, e.to_string()))?
    };
    let input = parse_ode_input(NAME, span, y0_value, ODE_COMPATIBILITY_EXTENSIONS)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;

    let result: OdeResult = solve_ode(NAME, method, &function, &input, &opts)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;

    let mut x = data.x.clone();
    x.extend(result.t.iter().skip(1).copied());
    let nodes = x.len();
    let n = data.n;
    let mut y = data.y.clone();
    for row in result.y_rows.iter().skip(1) {
        y.extend(row.iter().copied());
    }

    // Derivatives for deval: reuse stored values, otherwise evaluate.
    let mut yp = vec![0.0; n * nodes];
    if let Some(stored) = &data.yp {
        yp[..stored.len()].copy_from_slice(stored);
    } else {
        for (index, t) in data.x.iter().enumerate() {
            let row = eval_rhs(NAME, &function, *t, &state_row(&data, index), &input).await?;
            for (component, value) in row.iter().enumerate() {
                yp[component + index * n] = *value;
            }
        }
    }
    for (offset, row) in result.y_rows.iter().skip(1).enumerate() {
        let t = result.t[offset + 1];
        let derivative = eval_rhs(NAME, &function, t, row, &input).await?;
        for (component, value) in derivative.iter().enumerate() {
            yp[component + (data.x.len() + offset) * n] = *value;
        }
    }

    let mut extdata = data.extdata.clone().unwrap_or_else(StructValue::new);
    extdata.insert("odefun", function);
    if let Some(options) = options {
        extdata.insert("options", Value::Struct(options));
    } else if !extdata.fields.contains_key("options") {
        let empty = Tensor::new(Vec::new(), vec![0, 0])
            .map(Value::Tensor)
            .map_err(|e| error_with_detail(&ERROR_INTERNAL, e.to_string()))?;
        extdata.insert("options", empty);
    }
    if !extdata.fields.contains_key("varargin") {
        extdata.insert(
            "varargin",
            Value::Cell(
                runmat_value::CellArray::new(Vec::new(), 1, 0)
                    .map_err(|e| error_with_detail(&ERROR_INTERNAL, e.to_string()))?,
            ),
        );
    }

    let mut stats = StructValue::new();
    let previous_steps = stat_field(data.stats.as_ref(), "nsteps");
    let previous_failed = stat_field(data.stats.as_ref(), "nfailed");
    let previous_evals = stat_field(data.stats.as_ref(), "nfevals");
    stats.insert("nsteps", Value::Num(previous_steps + result.nsteps as f64));
    stats.insert("nfailed", Value::Num(previous_failed + result.nfailed as f64));
    stats.insert(
        "nfevals",
        Value::Num(previous_evals + result.nfevals as f64),
    );
    stats.insert("tfinal", Value::Num(tfinal));

    let x_value = Tensor::new(x, vec![1, nodes])
        .map(Value::Tensor)
        .map_err(|e| error_with_detail(&ERROR_INTERNAL, e.to_string()))?;
    let y_value = Tensor::new(y, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|e| error_with_detail(&ERROR_INTERNAL, e.to_string()))?;
    let yp_value = Tensor::new(yp, vec![n, nodes])
        .map(Value::Tensor)
        .map_err(|e| error_with_detail(&ERROR_INTERNAL, e.to_string()))?;
    let mut idata = StructValue::new();
    idata.insert("yp", yp_value);

    let mut ext = StructValue::new();
    ext.insert("solver", Value::CharArray(CharArray::new_row(&data.solver)));
    ext.insert("extdata", Value::Struct(extdata));
    ext.insert("x", x_value);
    ext.insert("y", y_value);
    ext.insert("stats", Value::Struct(stats));
    ext.insert("idata", Value::Struct(idata));
    Ok(Value::Struct(ext))
}

fn state_row(data: &Solution, index: usize) -> Vec<f64> {
    (0..data.n)
        .map(|component| data.y[component + index * data.n])
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn odextend_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = ODEXTEND_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "solext = odextend(sol, odefun, tfinal)",
                "solext = odextend(sol, odefun, tfinal, y0)",
                "solext = odextend(sol, odefun, tfinal, y0, options)",
            ]
        );
    }

    #[test]
    fn odextend_rejects_non_struct_solution() {
        let err = parse_solution(&Value::Num(1.0))
            .err()
            .expect("expected invalid sol");
        assert_eq!(err.identifier(), ERROR_INVALID_ARGUMENT.identifier);
    }
}
