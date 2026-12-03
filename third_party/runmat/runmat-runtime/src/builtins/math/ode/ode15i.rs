//! MATLAB-compatible `ode15i` builtin (fully implicit ODE integration).

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::Value;

use crate::builtins::common::spec::{
    BroadcastSemantics, BuiltinFusionSpec, BuiltinGpuSpec, ConstantStrategy, GpuOpKind,
    ReductionNaN, ResidencyPolicy, ShapeRequirements,
};
use crate::builtins::math::ode::common::{
    build_ode_output, define_ode_integer_contract, ode_options_from_struct, parse_ode_input,
    parse_ode_state, parse_options, prepare_ode_options, solve_implicit_ode,
};
use crate::builtins::math::ode::type_resolvers::ode_solution_type;
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

const NAME: &str = "ode15i";

define_ode_integer_contract!("ode15i", "Ode15i");

const OUTPUT_Y: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "y",
    ty: BuiltinParamType::NumericArray,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Solution states evaluated over tspan.",
}];

const OUTPUT_TY: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "t",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Time points selected by solver.",
    },
    BuiltinParamDescriptor {
        name: "y",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution states at each returned time point.",
    },
];

const INPUTS_CORE: [BuiltinParamDescriptor; 4] = [
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Implicit ODE callback f(t, y, yp).",
    },
    BuiltinParamDescriptor {
        name: "tspan",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Time interval or monotonic time vector.",
    },
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial state vector/value.",
    },
    BuiltinParamDescriptor {
        name: "yp0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial derivative vector/value consistent with f(t0, y0, yp0) = 0.",
    },
];

const INPUTS_WITH_OPTIONS: [BuiltinParamDescriptor; 5] = [
    BuiltinParamDescriptor {
        name: "odefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Implicit ODE callback f(t, y, yp).",
    },
    BuiltinParamDescriptor {
        name: "tspan",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Time interval or monotonic time vector.",
    },
    BuiltinParamDescriptor {
        name: "y0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial state vector/value.",
    },
    BuiltinParamDescriptor {
        name: "yp0",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Initial derivative vector/value consistent with f(t0, y0, yp0) = 0.",
    },
    BuiltinParamDescriptor {
        name: "options",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Optional struct with tolerances and step controls.",
    },
];

const SIGNATURES: [BuiltinSignatureDescriptor; 4] = [
    BuiltinSignatureDescriptor {
        label: "y = ode15i(odefun, tspan, y0, yp0)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_Y,
    },
    BuiltinSignatureDescriptor {
        label: "y = ode15i(odefun, tspan, y0, yp0, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_Y,
    },
    BuiltinSignatureDescriptor {
        label: "[t, y] = ode15i(odefun, tspan, y0, yp0)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_TY,
    },
    BuiltinSignatureDescriptor {
        label: "[t, y] = ode15i(odefun, tspan, y0, yp0, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_TY,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ODE15I.INVALID_ARGUMENT",
    identifier: Some("RunMat:ode15i:InvalidArgument"),
    when: "Input argument count/options struct grammar is invalid.",
    message: "ode15i: invalid argument",
};

const ERROR_INVALID_INPUT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ODE15I.INVALID_INPUT",
    identifier: Some("RunMat:ode15i:InvalidInput"),
    when: "Implicit ODE input/state/callback semantics are invalid for integration.",
    message: "ode15i: invalid input",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ODE15I.INTERNAL",
    identifier: Some("RunMat:ode15i:Internal"),
    when: "Internal output materialization fails.",
    message: "ode15i: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 3] = [ERROR_INVALID_ARGUMENT, ERROR_INVALID_INPUT, ERROR_INTERNAL];

pub const ODE15I_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &SIGNATURES,
    output_mode: BuiltinOutputMode::ByRequestedOutputCount,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &ERRORS,
};

fn error_with_detail(error: &'static BuiltinErrorDescriptor, detail: impl AsRef<str>) -> RuntimeError {
    let detail = detail.as_ref();
    let message = if detail.starts_with("ode15i:") {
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

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::ode::ode15i")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "ode15i",
    op_kind: GpuOpKind::Custom("ode-solve-implicit"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Fully implicit integration runs on the host. RHS callbacks may call GPU-aware builtins.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::ode::ode15i")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "ode15i",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "Implicit ODE integration repeatedly invokes user callbacks and terminates fusion planning.",
};

#[runtime_builtin(
    name = "ode15i",
    category = "math/ode",
    summary = "Solve fully implicit ODE systems f(t, y, yp) = 0 with implicit integration.",
    keywords = "ode15i,ode,implicit,fully implicit,adaptive step",
    accel = "sink",
    type_resolver(ode_solution_type),
    descriptor(crate::builtins::math::ode::ode15i::ODE15I_DESCRIPTOR),
    extensions(crate::builtins::math::ode::ode15i::EXTENSIONS),
    integer_capabilities(crate::builtins::math::ode::ode15i::INTEGER_CAPABILITIES),
    builtin_path = "crate::builtins::math::ode::ode15i"
)]
async fn ode15i_builtin(
    function: Value,
    tspan: Value,
    y0: Value,
    yp0: Value,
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
    let options = prepare_ode_options(NAME, options, ODE_COMPATIBILITY_EXTENSIONS)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let opts = ode_options_from_struct(NAME, options.as_ref())
        .map_err(|err| map_error(err, &ERROR_INVALID_ARGUMENT))?;
    let input = parse_ode_input(NAME, tspan, y0, ODE_COMPATIBILITY_EXTENSIONS)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    let (yp_values, _shape, _scalar) =
        parse_ode_state(NAME, "yp0", yp0, ODE_COMPATIBILITY_EXTENSIONS)
            .await
            .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    if yp_values.len() != input.y0.len() {
        return Err(error_with_detail(
            &ERROR_INVALID_INPUT,
            "yp0 length must match y0",
        ));
    }
    let result = solve_implicit_ode(NAME, &function, &input, &yp_values, &opts)
        .await
        .map_err(|err| map_error(err, &ERROR_INVALID_INPUT))?;
    build_ode_output(NAME, result, None, options.as_ref(), Some(&input))
        .await
        .map_err(|err| map_error(err, &ERROR_INTERNAL))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ode15i_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = ODE15I_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "y = ode15i(odefun, tspan, y0, yp0)",
                "y = ode15i(odefun, tspan, y0, yp0, options)",
                "[t, y] = ode15i(odefun, tspan, y0, yp0)",
                "[t, y] = ode15i(odefun, tspan, y0, yp0, options)",
            ]
        );
    }

    #[test]
    fn ode15i_descriptor_errors_have_stable_codes() {
        let codes: Vec<&str> = ODE15I_DESCRIPTOR.errors.iter().map(|error| error.code).collect();
        assert_eq!(
            codes,
            vec![
                "RM.ODE15I.INVALID_ARGUMENT",
                "RM.ODE15I.INVALID_INPUT",
                "RM.ODE15I.INTERNAL",
            ]
        );
    }
}
