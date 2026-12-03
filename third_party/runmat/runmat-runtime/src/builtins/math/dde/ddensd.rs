//! MATLAB-compatible `ddensd` builtin (neutral delay differential equations).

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
use crate::builtins::math::dde::common::{
    delay_error, map_delay_error, numeric_values, solve_delay, DelayErrors, DelayInput, DelaySpec,
    HistorySource, SolLayout,
};
use crate::builtins::math::ode::common::{ode_options_from_struct, parse_options};
use crate::builtins::math::optim::common::value_to_real_vector;
use crate::BuiltinResult;

const NAME: &str = "ddensd";

const INPUTS_CORE: [BuiltinParamDescriptor; 5] = [
    BuiltinParamDescriptor {
        name: "ddefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Neutral delay ODE callback f(t, y, Z, YP).",
    },
    BuiltinParamDescriptor {
        name: "dely",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution delays dely(t, y) (or constant vector).",
    },
    BuiltinParamDescriptor {
        name: "delyp",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Derivative delays delyp(t, y, yp) (or constant vector).",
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

const INPUTS_WITH_OPTIONS: [BuiltinParamDescriptor; 6] = [
    BuiltinParamDescriptor {
        name: "ddefun",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Neutral delay ODE callback f(t, y, Z, YP).",
    },
    BuiltinParamDescriptor {
        name: "dely",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Solution delays dely(t, y) (or constant vector).",
    },
    BuiltinParamDescriptor {
        name: "delyp",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Derivative delays delyp(t, y, yp) (or constant vector).",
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
    description: "Solution struct with fields solver, history, x, y, stats, yp and IVP.",
}];

const SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "sol = ddensd(ddefun, dely, delyp, history, tspan)",
        inputs: &INPUTS_CORE,
        outputs: &OUTPUT_SOL,
    },
    BuiltinSignatureDescriptor {
        label: "sol = ddensd(ddefun, dely, delyp, history, tspan, options)",
        inputs: &INPUTS_WITH_OPTIONS,
        outputs: &OUTPUT_SOL,
    },
];

const ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDENSD.INVALID_ARGUMENT",
    identifier: Some("RunMat:ddensd:InvalidArgument"),
    when: "Argument count or delays/history/tspan grammar is invalid.",
    message: "ddensd: invalid argument",
};

const ERROR_INVALID_DELAY: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDENSD.INVALID_DELAY",
    identifier: Some("MATLAB:ddensd:NotPosDelays"),
    when: "Every delay must be finite and non-negative; derivative delays must be positive.",
    message: "ddensd: the delays must be positive",
};

const ERROR_INVALID_INPUT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDENSD.INVALID_INPUT",
    identifier: Some("RunMat:ddensd:InvalidInput"),
    when: "The neutral DDE cannot be integrated (callback failure or step underflow).",
    message: "ddensd: integration failed",
};

const ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.DDENSD.INTERNAL",
    identifier: Some("RunMat:ddensd:Internal"),
    when: "Internal output materialization fails.",
    message: "ddensd: internal runtime failure",
};

const ERRORS: [BuiltinErrorDescriptor; 4] = [
    ERROR_INVALID_ARGUMENT,
    ERROR_INVALID_DELAY,
    ERROR_INVALID_INPUT,
    ERROR_INTERNAL,
];

pub const DDENSD_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &ERRORS,
};

fn errors_spec() -> DelayErrors {
    DelayErrors {
        builtin: NAME,
        invalid_argument: ERROR_INVALID_ARGUMENT.identifier,
        invalid_input: ERROR_INVALID_INPUT.identifier,
        invalid_delay: ERROR_INVALID_DELAY.identifier,
        internal: ERROR_INTERNAL.identifier,
    }
}

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::math::dde::ddensd")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "ddensd",
    op_kind: GpuOpKind::Custom("dde-solve-neutral"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes: "Neutral-delay integration runs on the host. Callbacks may call GPU-aware builtins.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::math::dde::ddensd")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "ddensd",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "ddensd repeatedly invokes user callbacks and terminates fusion planning.",
};

fn is_function_handle(value: &Value) -> bool {
    matches!(
        value,
        Value::FunctionHandle(_)
            | Value::ExternalFunctionHandle(_)
            | Value::MethodFunctionHandle(_)
            | Value::BoundFunctionHandle { .. }
            | Value::Closure(_)
    )
}

async fn parse_delay_input(value: &Value, role: &str) -> BuiltinResult<DelayInput> {
    let errors = errors_spec();
    if is_function_handle(value) {
        return Ok(DelayInput::Function(value.clone()));
    }
    let gathered = crate::dispatcher::gather_if_needed_async(value)
        .await
        .map_err(|err| map_delay_error(&errors, err, errors.invalid_argument))?;
    let values = value_to_real_vector(NAME, gathered)
        .await
        .map_err(|err| map_delay_error(&errors, err, errors.invalid_argument))?;
    if values.is_empty() {
        return Err(delay_error(
            &errors,
            errors.invalid_argument,
            format!("{role} must be a delay function or constant vector"),
        ));
    }
    Ok(DelayInput::Constant(values))
}

async fn parse_history(value: &Value) -> BuiltinResult<HistorySource> {
    let errors = errors_spec();
    if is_function_handle(value) {
        return Ok(HistorySource::Function(value.clone()));
    }
    let gathered = crate::dispatcher::gather_if_needed_async(value)
        .await
        .map_err(|err| map_delay_error(&errors, err, errors.invalid_argument))?;
    let values = numeric_values(&gathered).ok_or_else(|| {
        delay_error(
            &errors,
            errors.invalid_argument,
            "history must be numeric or a function of t",
        )
    })?;
    if values.is_empty() {
        return Err(delay_error(
            &errors,
            errors.invalid_argument,
            "history must not be empty",
        ));
    }
    Ok(HistorySource::Constant(values))
}

#[runtime_builtin(
    name = "ddensd",
    category = "math/dde",
    summary = "Solve neutral delay differential equations (delays in the state and its derivative).",
    keywords = "ddensd,dde,neutral delay,delay differential,variable delay",
    accel = "sink",
    type_resolver(crate::builtins::math::ode::type_resolvers::ode_solution_type),
    descriptor(crate::builtins::math::dde::ddensd::DDENSD_DESCRIPTOR),
    builtin_path = "crate::builtins::math::dde::ddensd"
)]
async fn ddensd_builtin(
    ddefun: Value,
    dely: Value,
    delyp: Value,
    history: Value,
    tspan: Value,
    rest: Vec<Value>,
) -> BuiltinResult<Value> {
    let errors = errors_spec();
    if rest.len() > 1 {
        return Err(delay_error(
            &errors,
            errors.invalid_argument,
            "too many input arguments",
        ));
    }
    let options = parse_options(NAME, rest.first())
        .map_err(|err| map_delay_error(&errors, err, errors.invalid_argument))?;
    let opts = ode_options_from_struct(NAME, options.as_ref())
        .map_err(|err| map_delay_error(&errors, err, errors.invalid_argument))?;

    let spec = DelaySpec::Neutral {
        delay: parse_delay_input(&dely, "dely").await?,
        yp_delay: parse_delay_input(&delyp, "delyp").await?,
    };
    let history_source = parse_history(&history).await?;

    let tspan_values = {
        let gathered = crate::dispatcher::gather_if_needed_async(&tspan)
            .await
            .map_err(|err| map_delay_error(&errors, err, errors.invalid_argument))?;
        value_to_real_vector(NAME, gathered)
            .await
            .map_err(|err| map_delay_error(&errors, err, errors.invalid_argument))?
    };
    if tspan_values.len() < 2 {
        return Err(delay_error(
            &errors,
            errors.invalid_argument,
            "tspan must contain at least two time points",
        ));
    }
    if tspan_values.windows(2).any(|pair| pair[1] <= pair[0]) {
        return Err(delay_error(
            &errors,
            errors.invalid_argument,
            "tspan must be strictly increasing",
        ));
    }

    let layout = SolLayout {
        solver: "ddensd",
        include_discont: false,
        include_ivp: true,
    };
    solve_delay(
        &layout,
        &spec,
        &ddefun,
        history.clone(),
        &history_source,
        &tspan_values,
        opts.rel_tol,
        opts.abs_tol,
        opts.initial_step,
        opts.max_step,
        &errors,
    )
    .await
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ddensd_descriptor_signatures_cover_surface() {
        let labels: Vec<&str> = DDENSD_DESCRIPTOR
            .signatures
            .iter()
            .map(|signature| signature.label)
            .collect();
        assert_eq!(
            labels,
            vec![
                "sol = ddensd(ddefun, dely, delyp, history, tspan)",
                "sol = ddensd(ddefun, dely, delyp, history, tspan, options)",
            ]
        );
    }

    #[test]
    fn ddensd_descriptor_errors_have_stable_codes() {
        let codes: Vec<&str> = DDENSD_DESCRIPTOR
            .errors
            .iter()
            .map(|error| error.code)
            .collect();
        assert_eq!(
            codes,
            vec![
                "RM.DDENSD.INVALID_ARGUMENT",
                "RM.DDENSD.INVALID_DELAY",
                "RM.DDENSD.INVALID_INPUT",
                "RM.DDENSD.INTERNAL",
            ]
        );
    }
}
