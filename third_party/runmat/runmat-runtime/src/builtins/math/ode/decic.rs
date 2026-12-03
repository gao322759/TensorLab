//! MATLAB-compatible `decic` builtin (consistent initial conditions for `ode15i`).

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{Tensor, Value};

use crate::builtins::common::spec::{
    BroadcastSemantics, BuiltinFusionSpec, BuiltinGpuSpec, ConstantStrategy, GpuOpKind,
    ReductionNaN, ResidencyPolicy, ShapeRequirements,
};
use crate::builtins::math::ode::common::{
    build_ode_input, define_ode_integer_contract, parse_ode_state, parse_options, solve_decic,
};
use crate::builtins::math::ode::type_resolvers::ode_solution_type;
use crate::{build_runtime_error, output_count, BuiltinResult, RuntimeError};

const NAME: &str = "decic";

define_ode_integer_contract!("decic", "Decic");

const OUTPUT_Y0: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "y0",
    ty: BuiltinParamType::NumericArray,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Consistent initial state.",
}];

const OUTPUT_Y0_YP0: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Consistent initial state.",
    },
    BuiltinParamDescriptor {
        name: "yp0",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Consistent initial derivative.",
    },
];

const OUTPUT_Y0_YP0_RES: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Consistent initial state.",
    },
    BuiltinParamDescriptor {
        name: "yp0",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Consistent initial derivative.",
    },
    BuiltinParamDescriptor {
        name: "resnorm",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Norm of the residual f(t0, y0, yp0).",
    },
];

const INPUTS_CORE: [BuiltinParamDescriptor; 6] = [
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Implicit ODE callback f(t, y, yp).",
    },
    BuiltinParamDescriptor {
        name: "t0",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial time.",
    },
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial state guess.",
    },
    BuiltinParamDescriptor {
        name: "fixed_y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Mask of fixed state components (empty keeps every component).",
    },
    BuiltinParamDescriptor {
        name: "yp0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial derivative guess.",
    },
    BuiltinParamDescriptor {
        name: "fixed_yp0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Mask of fixed derivative components (empty frees every component).",
    },
];

const INPUTS_WITH_OPTIONS: [BuiltinParamDescriptor; 7] = [
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Implicit ODE callback f(t, y, yp).",
    },
    BuiltinParamDescriptor {
        name: "t0",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial time.",
    },
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial state guess.",
    },
    BuiltinParamDescriptor {
        name: "fixed_y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Mask of fixed state components (empty keeps every component).",
    },
    BuiltinParamDescriptor {
        name: "yp0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial derivative guess.",
    },
    BuiltinParamDescriptor {
        name: "fixed_yp0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Mask of fixed derivative components (empty frees every component).",
    },
    BuiltinParamDescriptor {
        name: "options",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional odeset struct (validated, tolerances unused).",
    },
];

const SIGNATURES: [BuiltinSignatureDescriptor; 3] = [
    BuiltinSignatureDescriptor {
        label: "y0 = decic(odefun, t0, y0, fixed_y0, yp0, fixed_yp0)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_Y0,
    },
    BuiltinSignatureDescriptor {
        label: "[y0, yp0] = decic(odefun, t0, y0, fixed_y0, yp0, fixed_yp0, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_Y0_YP0,
    },
    BuiltinSignatureDescriptor {
        label: "[y0, yp0, resnorm] = decic(odefun, t0, y0, fixed_y0, yp0, fixed_yp0, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_Y0_YP0_RES,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DECIC.INVALID_ARGUMENT",
    identifier: Some("RunMat:decic:InvalidArgument"),
    when: "Input argument count/mask grammar is invalid.",
    message: "decic: invalid argument",
};

const ERROR_INVALID_INPUT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DECIC.INVALID_INPUT",
    identifier: Some("RunMat:decic:InvalidInput"),
    when: "Initial conditions cannot be made consistent with f(t0, y0, yp0) = 0.",
    message: "decic: invalid input",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DECIC.INTERNAL",
    identifier: Some("RunMat:decic:Internal"),
    when: "Internal output materialization fails.",
    message: "decic: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 3] = [ERROR_INVALID_ARGUMENT, ERROR_INVALID_INPUT, ERROR_INTERNAL];

pub const DECIC_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &SIGNATURES,
    output_mode: BuiltinOutputMode::ByRequestedOutputCount,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &ERRORS,
};

fn error_with_detail(error: &'static BuiltinErrorDescriptor, detail: impl AsRef<str>) -> RuntimeError {
    let detail = detail.as_ref();
    let message = if detail.starts_with("decic:") {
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

async fn parse_scalar(name: &str, role: &str, value: Value) -> BuiltinResult<f64> {
    let gathered = crate::dispatcher::gather_if_needed_async(&value)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let values = crate::builtins::math::optim::common::value_to_real_vector(name, gathered)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    if values.len() != 1 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            format!("{role} must be a numeric scalar"),
        ));
    }
    Ok(values[0])
}

async fn parse_mask(
    name: &str,
    role: &str,
    value: Value,
    n: usize,
    default_fixed: bool,
) -> BuiltinResult<Vec<bool>> {
    let gathered = crate::dispatcher::gather_if_needed_async(&value)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let values = crate::builtins::math::optim::common::value_to_real_vector(name, gathered)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    if values.is_empty() {
        return Ok(vec![default_fixed; n]);
    }
    if values.len() != n {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            format!("{role} must have {n} elements"),
        ));
    }
    Ok(values.iter().map(|value| *value != 0.0).collect())
}

fn state_value(name: &str, values: Vec<f64>, shape: &[usize], scalar: bool) -> BuiltinResult<Value> {
    if scalar {
        return Ok(Value::Num(values[0]));
    }
    Tensor::new(values, shape.to_vec())
        .map(Value::Tensor)
        .map_err(|message| error_with_detail(&ERROR_INTERNAL, format!("{name}: {message}")))
}

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::ode::decic")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "decic",
    op_kind: GpuOpKind::Custom("ode-consistent-ic"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Consistent-initial-condition Newton iteration runs on the host.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::ode::decic")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "decic",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "decic repeatedly invokes the user callback and terminates fusion planning.",
};

#[runtime_builtin(
    name = "decic",
    category = "math/ode",
    summary = "Compute consistent initial conditions for the fully implicit solver ode15i.",
    keywords = "decic,ode,implicit,initial conditions,consistent",
    accel = "sink",
    type_resolver(ode_solution_type),
    descriptor(crate::builtins::math::ode::decic::DECIC_DESCRIPTOR),
    extensions(crate::builtins::math::ode::decic::EXTENSIONS),
    integer_capabilities(crate::builtins::math::ode::decic::INTEGER_CAPABILITIES),
    builtin_path = "crate::builtins::math::ode::decic"
)]
async fn decic_builtin(
    function: Value,
    t0: Value,
    y0: Value,
    fixed_y0: Value,
    yp0: Value,
    fixed_yp0: Value,
    rest: Vec<Value>,
) -> BuiltinResult<Value> {
    if rest.len() > 1 {
        return Err(error_with_detail(
            &ERROR_INVALID_ARGUMENT,
            "too many input arguments",
        ));
    }
    let _options = parse_options(NAME, rest.first())
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let t0 = parse_scalar(NAME, "t0", t0).await?;
    let (y_values, y_shape, scalar_state) =
        parse_ode_state(NAME, "y0", y0, ODE_COMPATIBILITY_EXTENSIONS)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    let (yp_values, _yp_shape, _yp_scalar) =
        parse_ode_state(NAME, "yp0", yp0, ODE_COMPATIBILITY_EXTENSIONS)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    if yp_values.len() != y_values.len() {
        return Err(error_with_detail(
            &ERROR_INVALID_INPUT,
            "yp0 length must match y0",
        ));
    }
    let n = y_values.len();
    let fixed_y = parse_mask(NAME, "fixed_y0", fixed_y0, n, true).await?;
    let fixed_yp = parse_mask(NAME, "fixed_yp0", fixed_yp0, n, false).await?;

    let input = build_ode_input(
        y_values.clone(),
        y_shape.clone(),
        scalar_state,
        ODE_COMPATIBILITY_EXTENSIONS,
    );
    let (y_out, yp_out, resnorm) =
        solve_decic(NAME, &function, t0, &y_values, &fixed_y, &yp_values, &fixed_yp, &input)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;

    let y_value = state_value(NAME, y_out, &y_shape, scalar_state)?;
    let yp_value = state_value(NAME, yp_out, &y_shape, scalar_state)?;
    let resnorm_value = Value::Num(resnorm);

    if let Some(count) = output_count::current_output_count() {
        if count == 0 {
            return Ok(Value::OutputList(Vec::new()));
        }
        if count == 1 {
            return Ok(Value::OutputList(vec![y_value]));
        }
        if count == 2 {
            return Ok(Value::OutputList(vec![y_value, yp_value]));
        }
        return Ok(output_count::output_list_with_padding(
            count,
            vec![y_value, yp_value, resnorm_value],
        ));
    }
    Ok(y_value)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn decic_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = DECIC_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "y0 = decic(odefun, t0, y0, fixed_y0, yp0, fixed_yp0)",
                "[y0, yp0] = decic(odefun, t0, y0, fixed_y0, yp0, fixed_yp0, options)",
                "[y0, yp0, resnorm] = decic(odefun, t0, y0, fixed_y0, yp0, fixed_yp0, options)",
            ]
        );
    }

    #[test]
    fn decic_descriptor_errors_have_stable_codes() {
        let codes: Vec<&str> = DECIC_DESCRIPTOR.errors.iter().map(|error| error.code).collect();
        assert_eq!(
            codes,
            vec![
                "RM.DECIC.INVALID_ARGUMENT",
                "RM.DECIC.INVALID_INPUT",
                "RM.DECIC.INTERNAL",
            ]
        );
    }
}
