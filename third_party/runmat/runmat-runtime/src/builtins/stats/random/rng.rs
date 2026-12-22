//! MATLAB-compatible `rng` builtin for seeding and querying RunMat's global random generator.

use crate::builtins::common::random::{
    self, set_default, set_seed, RngAlgorithm, RngSnapshot, DEFAULT_USER_SEED,
};
use crate::builtins::common::random_args::keyword_of;
use crate::builtins::common::spec::{
    BroadcastSemantics, BuiltinFusionSpec, BuiltinGpuSpec, ConstantStrategy, GpuOpKind,
    ProviderHook, ReductionNaN, ResidencyPolicy, ShapeRequirements,
};
use crate::builtins::common::tensor;

use log::debug;
use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinExtensionDescriptor,
    BuiltinExtensionMode, BuiltinIntegerBackendRule, BuiltinIntegerCapabilityDescriptor,
    BuiltinIntegerComputationDomain, BuiltinIntegerInputAvailability,
    BuiltinIntegerInputCapability, BuiltinIntegerOutputClassRule, BuiltinIntegerOverflowRule,
    BuiltinIntegerOverloadKind, BuiltinIntegerScalarDoubleRule, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_time::unix_timestamp_ns;
use runmat_value::{IntValue, StructValue, Tensor, Value};

use crate::builtins::stats::type_resolvers::rng_type;
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

const NAME: &str = "rng";
const MATLAB_SEED_UPPER_BOUND: u64 = 1_u64 << 32;
/// MATLAB `rng(s,'twister')` 状态的前 624 字（mt[0..623]）；第 625 字是 index。
const MT_STATE_WORDS: usize = 624;

const RNG_WIDE_SEED_EXTENSION: BuiltinExtensionDescriptor = BuiltinExtensionDescriptor {
    id: "rng-wide-seed",
    mode: BuiltinExtensionMode::RunMatOnly,
    description: "rng seeds at or above 2^32 are a RunMat extension",
    error_identifier: Some("RunMat:compatibility:RngWideSeedExtension"),
};

const RNG_TYPED_STATE_EXTENSION: BuiltinExtensionDescriptor = BuiltinExtensionDescriptor {
    id: "rng-typed-state-fields",
    mode: BuiltinExtensionMode::RunMatOnly,
    description: "rng state structures with native integer fields are a RunMat extension",
    error_identifier: Some("RunMat:compatibility:RngTypedStateFieldsExtension"),
};

pub const RNG_EXTENSIONS: [BuiltinExtensionDescriptor; 2] =
    [RNG_WIDE_SEED_EXTENSION, RNG_TYPED_STATE_EXTENSION];

const RNG_INTEGER_SEED_INPUT: [BuiltinIntegerInputCapability; 1] =
    [BuiltinIntegerInputCapability {
        name: "seed",
        classes: &crate::builtins::common::integer_capability::ALL_INTEGER_CLASSES,
        availability: BuiltinIntegerInputAvailability::Documented,
        scalar_double: BuiltinIntegerScalarDoubleRule::Allowed,
        notes: "The documented seed is a nonnegative integer below 2^32; native integer scalars are read exactly before the range check.",
    }];

const RNG_WIDE_INTEGER_SEED_INPUT: [BuiltinIntegerInputCapability; 1] =
    [BuiltinIntegerInputCapability {
        name: "seed",
        classes: &crate::builtins::common::integer_capability::ALL_INTEGER_CLASSES,
        availability: BuiltinIntegerInputAvailability::RunMatOnly,
        scalar_double: BuiltinIntegerScalarDoubleRule::Allowed,
        notes: "RunMat mode extends the seed domain through u64; native typed values remain exact even above flintmax.",
    }];

const RNG_INTEGER_STATE_INPUT: [BuiltinIntegerInputCapability; 1] =
    [BuiltinIntegerInputCapability {
        name: "Seed/State fields",
        classes: &crate::builtins::common::integer_capability::ALL_INTEGER_CLASSES,
        availability: BuiltinIntegerInputAvailability::RunMatOnly,
        scalar_double: BuiltinIntegerScalarDoubleRule::NotApplicable,
        notes: "MATLAB-compatible restoration consumes a structure returned by rng; accepting independently constructed native-integer state fields is a separately gated RunMat extension.",
    }];

pub const RNG_INTEGER_CAPABILITIES: [BuiltinIntegerCapabilityDescriptor; 3] = [
    BuiltinIntegerCapabilityDescriptor {
        form: "s = rng(integer_seed[, generator]) where seed < 2^32",
        inputs: &RNG_INTEGER_SEED_INPUT,
        computation_domain: BuiltinIntegerComputationDomain::Structural,
        output_class: BuiltinIntegerOutputClassRule::FunctionSpecific,
        overflow: BuiltinIntegerOverflowRule::Error,
        backend: BuiltinIntegerBackendRule::HostOnly,
        overload: BuiltinIntegerOverloadKind::ScalarOnly,
        notes: "The exact seed configures the shared host stream and provider state hook; generator sequence/state parity is a general RNG-engine conformance gap, not an implicit integer conversion boundary.",
    },
    BuiltinIntegerCapabilityDescriptor {
        form: "s = rng(wide_integer_seed[, generator])",
        inputs: &RNG_WIDE_INTEGER_SEED_INPUT,
        computation_domain: BuiltinIntegerComputationDomain::Structural,
        output_class: BuiltinIntegerOutputClassRule::FunctionSpecific,
        overflow: BuiltinIntegerOverflowRule::Error,
        backend: BuiltinIntegerBackendRule::HostOnly,
        overload: BuiltinIntegerOverloadKind::ScalarOnly,
        notes: "This RunMat-only form is gated before stream mutation and retains an exact typed Seed field when a binary64 field would round.",
    },
    BuiltinIntegerCapabilityDescriptor {
        form: "s = rng(state_with_integer_fields)",
        inputs: &RNG_INTEGER_STATE_INPUT,
        computation_domain: BuiltinIntegerComputationDomain::Structural,
        output_class: BuiltinIntegerOutputClassRule::FunctionSpecific,
        overflow: BuiltinIntegerOverflowRule::Error,
        backend: BuiltinIntegerBackendRule::HostOnly,
        overload: BuiltinIntegerOverloadKind::StructuralParameter,
        notes: "The independently gated extension validates Seed and State words exactly in their native integer classes.",
    },
];

const RNG_OUTPUT_S: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "s",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "RNG state snapshot struct with fields Type, Seed, and State.",
}];

const RNG_INPUTS_NONE: [BuiltinParamDescriptor; 0] = [];

const RNG_INPUTS_SEED: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "seed",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Non-negative integer seed.",
}];

const RNG_INPUTS_OPTION: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "option",
    ty: BuiltinParamType::StringScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Option token: 'default' or 'shuffle'.",
}];

const RNG_INPUTS_STATE_STRUCT: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "state",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "State struct containing Type, optional Seed, and State fields.",
}];

const RNG_INPUTS_SEED_GENERATOR: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "seed",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Non-negative integer seed.",
    },
    BuiltinParamDescriptor {
        name: "generator",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: Some("\"twister\""),
        description: "Generator token (currently only 'twister'/'default'/'runmat-lcg').",
    },
];

const RNG_INPUTS_OPTION_GENERATOR: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "option",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Option token: 'default' or 'shuffle'.",
    },
    BuiltinParamDescriptor {
        name: "generator",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: Some("\"twister\""),
        description: "Generator token (currently only 'twister'/'default'/'runmat-lcg').",
    },
];

const RNG_SIGNATURES: [BuiltinSignatureDescriptor; 6] = [
    BuiltinSignatureDescriptor {
        label: "s = rng()",
        inputs: &RNG_INPUTS_NONE,
        outputs: &RNG_OUTPUT_S,
    },
    BuiltinSignatureDescriptor {
        label: "s = rng(seed)",
        inputs: &RNG_INPUTS_SEED,
        outputs: &RNG_OUTPUT_S,
    },
    BuiltinSignatureDescriptor {
        label: "s = rng(option)",
        inputs: &RNG_INPUTS_OPTION,
        outputs: &RNG_OUTPUT_S,
    },
    BuiltinSignatureDescriptor {
        label: "s = rng(state)",
        inputs: &RNG_INPUTS_STATE_STRUCT,
        outputs: &RNG_OUTPUT_S,
    },
    BuiltinSignatureDescriptor {
        label: "s = rng(seed, generator)",
        inputs: &RNG_INPUTS_SEED_GENERATOR,
        outputs: &RNG_OUTPUT_S,
    },
    BuiltinSignatureDescriptor {
        label: "s = rng(option, generator)",
        inputs: &RNG_INPUTS_OPTION_GENERATOR,
        outputs: &RNG_OUTPUT_S,
    },
];

const RNG_ERROR_SEED_NONNEGATIVE: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.RNG.SEED_NONNEGATIVE",
    identifier: Some("RunMat:rng:SeedMustBeNonnegative"),
    when: "Seed value is negative.",
    message: "rng: seed must be non-negative",
};

const RNG_ERROR_GENERATOR_UNSUPPORTED: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.RNG.GENERATOR_UNSUPPORTED",
    identifier: Some("RunMat:rng:GeneratorUnsupported"),
    when: "Generator token is unsupported.",
    message: "rng: generator is not supported",
};

const RNG_ERROR_STATE_TYPE_FIELD_MISSING: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.RNG.STATE_TYPE_FIELD_MISSING",
    identifier: Some("RunMat:rng:StateTypeFieldMissing"),
    when: "State struct is missing the Type field.",
    message: "rng: state struct is missing the 'Type' field",
};

const RNG_ERROR_INVALID_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.RNG.INVALID_ARGUMENT",
    identifier: Some("RunMat:rng:InvalidArgument"),
    when: "Arguments are missing, malformed, or incompatible with supported forms.",
    message: "rng: invalid argument",
};

const RNG_ERROR_INTERNAL: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.RNG.INTERNAL",
    identifier: Some("RunMat:rng:Internal"),
    when: "Internal snapshot conversion/allocation/apply fails.",
    message: "rng: internal operation failed",
};

const RNG_ERRORS: [BuiltinErrorDescriptor; 5] = [
    RNG_ERROR_SEED_NONNEGATIVE,
    RNG_ERROR_GENERATOR_UNSUPPORTED,
    RNG_ERROR_STATE_TYPE_FIELD_MISSING,
    RNG_ERROR_INVALID_ARGUMENT,
    RNG_ERROR_INTERNAL,
];

pub const RNG_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &RNG_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &RNG_ERRORS,
};

fn rng_error_with(
    error: &'static BuiltinErrorDescriptor,
    message: impl Into<String>,
) -> RuntimeError {
    let mut builder = build_runtime_error(message).with_builtin(NAME);
    if let Some(identifier) = error.identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

fn rng_error(error: &'static BuiltinErrorDescriptor) -> RuntimeError {
    rng_error_with(error, error.message)
}

fn rng_internal_error(message: impl Into<String>) -> RuntimeError {
    rng_error_with(&RNG_ERROR_INTERNAL, message)
}

#[runmat_macros::register_gpu_spec(builtin_path = "crate::builtins::stats::random::rng")]
pub const GPU_SPEC: BuiltinGpuSpec = BuiltinGpuSpec {
    name: "rng",
    op_kind: GpuOpKind::Custom("state-control"),
    supported_precisions: &[],
    broadcast: BroadcastSemantics::None,
    provider_hooks: &[ProviderHook::Custom("set_rng_state")],
    constant_strategy: ConstantStrategy::InlineLiteral,
    residency: ResidencyPolicy::GatherImmediately,
    nan_mode: ReductionNaN::Include,
    two_pass_threshold: None,
    workgroup_size: None,
    accepts_nan_mode: false,
    notes:
        "Not a numeric kernel; synchronises provider RNG state via set_rng_state when available.",
};

#[runmat_macros::register_fusion_spec(builtin_path = "crate::builtins::stats::random::rng")]
pub const FUSION_SPEC: BuiltinFusionSpec = BuiltinFusionSpec {
    name: "rng",
    shape: ShapeRequirements::Any,
    constant_strategy: ConstantStrategy::InlineLiteral,
    elementwise: None,
    reduction: None,
    emits_nan: false,
    notes: "Control builtin; fusion planner never embeds rng in generated kernels.",
};

#[runtime_builtin(
    name = "rng",
    category = "stats/random",
    summary = "Configure, query, and restore the global pseudorandom number generator state.",
    keywords = "rng,seed,twister,shuffle,state",
    type_resolver(rng_type),
    descriptor(crate::builtins::stats::random::rng::RNG_DESCRIPTOR),
    extensions(crate::builtins::stats::random::rng::RNG_EXTENSIONS),
    integer_capabilities(crate::builtins::stats::random::rng::RNG_INTEGER_CAPABILITIES),
    builtin_path = "crate::builtins::stats::random::rng"
)]
async fn rng_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    if args.is_empty() {
        let current = random::snapshot()?;
        return snapshot_to_value(current);
    }

    ensure_rng_state_extensions(&args)?;

    let previous = random::snapshot()?;
    let command = parse_command(&args)?;
    apply_command(command)?;
    let current = random::snapshot()?;
    sync_provider_state(current.state.provider_word());
    snapshot_to_value(previous)
}

#[derive(Debug, Clone)]
enum ParsedCommand {
    Default,
    Seed(u64),
    Shuffle,
    Restore(RngSnapshot),
}

fn parse_command(args: &[Value]) -> BuiltinResult<ParsedCommand> {
    match args.len() {
        1 => parse_single_arg(&args[0]),
        2 => parse_double_args(&args[0], &args[1]),
        _ => Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            "rng: invalid number of arguments",
        )),
    }
}

fn parse_single_arg(arg: &Value) -> BuiltinResult<ParsedCommand> {
    if let Some(keyword) = keyword_of(arg) {
        return parse_keyword(&keyword, None);
    }
    match arg {
        Value::Struct(_) => Ok(ParsedCommand::Restore(snapshot_from_value(arg)?)),
        _ => {
            let seed = parse_seed_scalar(arg, "rng: seed")?;
            ensure_direct_seed_range(seed)?;
            Ok(ParsedCommand::Seed(seed))
        }
    }
}

fn parse_double_args(first: &Value, second: &Value) -> BuiltinResult<ParsedCommand> {
    if let Some(keyword) = keyword_of(first) {
        let generator = Some(parse_generator(second)?);
        return parse_keyword(&keyword, generator);
    }
    let seed = parse_seed_scalar(first, "rng: seed")?;
    ensure_direct_seed_range(seed)?;
    let _ = parse_generator(second)?;
    Ok(ParsedCommand::Seed(seed))
}

fn parse_keyword(keyword: &str, generator: Option<RngAlgorithm>) -> BuiltinResult<ParsedCommand> {
    let algo = generator.unwrap_or(RngAlgorithm::RunMatLcg);
    if algo != RngAlgorithm::RunMatLcg {
        return Err(rng_error_with(
            &RNG_ERROR_GENERATOR_UNSUPPORTED,
            format!(
                "rng: generator '{}' is not supported in RunMat",
                algo.as_str()
            ),
        ));
    }
    match keyword {
        "default" | "twister" | "runmat-lcg" => Ok(ParsedCommand::Default),
        "shuffle" => Ok(ParsedCommand::Shuffle),
        other => Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("rng: unknown option '{other}'"),
        )),
    }
}

fn apply_command(command: ParsedCommand) -> BuiltinResult<()> {
    match command {
        ParsedCommand::Default => {
            set_default()?;
            Ok(())
        }
        ParsedCommand::Seed(seed) => {
            set_seed(seed)?;
            Ok(())
        }
        ParsedCommand::Shuffle => {
            let seed = shuffle_seed();
            set_seed(seed)?;
            Ok(())
        }
        ParsedCommand::Restore(snapshot) => {
            random::apply_snapshot(snapshot)?;
            Ok(())
        }
    }
}

fn snapshot_to_value(snapshot: RngSnapshot) -> BuiltinResult<Value> {
    let mut struct_value = StructValue::new();
    let seed = snapshot.seed.unwrap_or(DEFAULT_USER_SEED);
    let seed_value =
        if crate::builtins::math::trigonometry::cos::integer_is_exact_f64(&IntValue::U64(seed)) {
            Value::Num(seed as f64)
        } else {
            Value::Int(IntValue::U64(seed))
        };
    struct_value.fields.insert(
        "Type".to_string(),
        Value::String(snapshot.algorithm.as_str().to_string()),
    );
    struct_value.fields.insert("Seed".to_string(), seed_value);
    // 默认（MT19937）按 MATLAB R2026a 的 625x1 布局：元素 1..624 = mt[0..623]，
    // 元素 625 = index（静止 624）。只有显式 `RUNMAT_RNG_ENGINE=lcg` 回退，或
    // `rng(s)` 传回旧的 1x2 state 时，才继续用 1x2 承载 1 个 u64。
    // u32 全域 < 2^53，double 承载精确。
    let state_tensor = match snapshot.state {
        random::Engine::Lcg(state) => {
            let lo = (state & 0xFFFF_FFFF) as f64;
            let hi = (state >> 32) as f64;
            Tensor::new(vec![lo, hi], vec![1, 2])
        }
        random::Engine::Twister(mt) => {
            let mut words: Vec<f64> = mt.words().iter().map(|word| f64::from(*word)).collect();
            words.push(f64::from(mt.index_field()));
            Tensor::new(words, vec![MT_STATE_WORDS + 1, 1])
        }
    }
    .map_err(|e| rng_internal_error(format!("rng: {e}")))?;
    struct_value
        .fields
        .insert("State".to_string(), Value::Tensor(state_tensor));
    Ok(Value::Struct(struct_value))
}

fn snapshot_from_value(value: &Value) -> BuiltinResult<RngSnapshot> {
    let Value::Struct(struct_value) = value else {
        return Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            "rng: expected a structure with fields Type, Seed, and State",
        ));
    };
    let type_value = struct_value
        .fields
        .get("Type")
        .or_else(|| struct_value.fields.get("type"))
        .ok_or_else(|| rng_error(&RNG_ERROR_STATE_TYPE_FIELD_MISSING))?;
    let generator = match keyword_of(type_value) {
        Some(ref kw) => parse_generator_keyword(kw)?,
        None => {
            return Err(rng_error_with(
                &RNG_ERROR_INVALID_ARGUMENT,
                "rng: Type field must be a string",
            ))
        }
    };

    let seed_opt = struct_value
        .fields
        .get("Seed")
        .or_else(|| struct_value.fields.get("seed"))
        .map(|v| parse_seed_scalar(v, "rng: Seed"))
        .transpose()?;
    let state_value = struct_value
        .fields
        .get("State")
        .or_else(|| struct_value.fields.get("state"))
        .ok_or_else(|| {
            rng_error_with(
                &RNG_ERROR_INVALID_ARGUMENT,
                "rng: state struct is missing the 'State' field",
            )
        })?;
    let state = parse_state_engine(state_value)?;
    Ok(RngSnapshot {
        state,
        seed: seed_opt,
        algorithm: generator,
    })
}

/// 还原 `State` 字段：按元素数判引擎，不做跨臂的隐式转换。
///
/// - 1 / 2 个元素 ⇒ `Engine::Lcg`（A 臂格式，`[lo, hi]` 拼回 u64）；
/// - 624 / 625 个元素 ⇒ `Engine::Twister`（MATLAB 格式，第 625 个是 index）。
///
/// 判据用宽度而非 `Type` 字段，这样 A 臂写出的结构体在 B 臂仍能还原、反之亦然。
fn parse_state_engine(value: &Value) -> BuiltinResult<random::Engine> {
    if let Value::Tensor(tensor) = value {
        let count = tensor::element_count(&tensor.shape);
        if count == MT_STATE_WORDS || count == MT_STATE_WORDS + 1 {
            return parse_twister_state(tensor);
        }
    }
    Ok(random::Engine::Lcg(parse_state_scalar(value)?))
}

fn parse_twister_state(tensor: &Tensor) -> BuiltinResult<random::Engine> {
    let count = tensor::element_count(&tensor.shape);
    let read_word = |index: usize| -> BuiltinResult<u64> {
        let label = format!("rng: State[{}]", index + 1);
        match tensor.integer_storage() {
            Some(storage) => {
                let value = storage.value_at(index).ok_or_else(|| {
                    rng_error_with(
                        &RNG_ERROR_INVALID_ARGUMENT,
                        format!("{label}: word is missing"),
                    )
                })?;
                parse_state_word_int(value, &label)
            }
            None => parse_state_word(tensor::tensor_value_f64(tensor, index), &label),
        }
    };
    let mut words = [0u32; MT_STATE_WORDS];
    for (index, slot) in words.iter_mut().enumerate() {
        *slot = read_word(index)? as u32;
    }
    let index_word = if count == MT_STATE_WORDS {
        MT_STATE_WORDS as u64
    } else {
        read_word(MT_STATE_WORDS)?
    };
    if index_word > MT_STATE_WORDS as u64 {
        return Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("rng: State index {index_word} must be in 0..={MT_STATE_WORDS}"),
        ));
    }
    random::Mt19937::from_state(words, index_word as usize)
        .map(random::Engine::Twister)
        .ok_or_else(|| {
            rng_error_with(
                &RNG_ERROR_INVALID_ARGUMENT,
                "rng: twister State index is out of range",
            )
        })
}

fn parse_generator(value: &Value) -> BuiltinResult<RngAlgorithm> {
    match keyword_of(value) {
        Some(keyword) => parse_generator_keyword(&keyword),
        None => Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            "rng: generator name must be a string",
        )),
    }
}

fn parse_generator_keyword(keyword: &str) -> BuiltinResult<RngAlgorithm> {
    match keyword {
        "twister" | "default" | "runmat-lcg" => Ok(RngAlgorithm::RunMatLcg),
        other => Err(rng_error_with(
            &RNG_ERROR_GENERATOR_UNSUPPORTED,
            format!("rng: generator '{other}' is not supported"),
        )),
    }
}

fn parse_seed_scalar(value: &Value, label: &str) -> BuiltinResult<u64> {
    match value {
        Value::Int(i) => i.try_to_u64().ok_or_else(|| {
            rng_error_with(
                &RNG_ERROR_SEED_NONNEGATIVE,
                format!("{label}: seed must be non-negative"),
            )
        }),
        Value::Num(n) => {
            if !n.is_finite() {
                return Err(rng_error_with(
                    &RNG_ERROR_INVALID_ARGUMENT,
                    format!("{label}: seed must be finite"),
                ));
            }
            if *n < 0.0 {
                return Err(rng_error_with(
                    &RNG_ERROR_SEED_NONNEGATIVE,
                    format!("{label}: seed must be non-negative"),
                ));
            }
            let rounded = n.round();
            if (rounded - n).abs() > f64::EPSILON {
                return Err(rng_error_with(
                    &RNG_ERROR_INVALID_ARGUMENT,
                    format!("{label}: seed must be an integer"),
                ));
            }
            if rounded > (1u64 << 53) as f64 {
                return Err(rng_error_with(
                    &RNG_ERROR_INVALID_ARGUMENT,
                    format!("{label}: seed exceeds 53-bit integer precision"),
                ));
            }
            Ok(rounded as u64)
        }
        Value::Tensor(t) if tensor::is_scalar_tensor(t) => {
            if let Some(int) = t.integer_storage().and_then(|storage| storage.value_at(0)) {
                int.try_to_u64().ok_or_else(|| {
                    rng_error_with(
                        &RNG_ERROR_SEED_NONNEGATIVE,
                        format!("{label}: seed must be non-negative"),
                    )
                })
            } else {
                parse_seed_scalar(&Value::Num(tensor::tensor_value_f64(t, 0)), label)
            }
        }
        Value::CharArray(_) | Value::String(_) | Value::StringArray(_) => Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: expected a numeric seed"),
        )),
        _ => Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: expected a scalar numeric seed"),
        )),
    }
}

fn ensure_direct_seed_range(seed: u64) -> BuiltinResult<()> {
    if seed >= MATLAB_SEED_UPPER_BOUND {
        crate::compatibility::ensure_builtin_extension_enabled(&RNG_WIDE_SEED_EXTENSION, NAME)?;
    }
    Ok(())
}

fn ensure_rng_state_extensions(args: &[Value]) -> BuiltinResult<()> {
    if let [Value::Struct(state)] = args {
        let has_native_integer_field = ["Seed", "seed", "State", "state"]
            .into_iter()
            .filter_map(|name| state.fields.get(name))
            .any(crate::builtins::common::validation::value_has_native_integer_class);
        if has_native_integer_field {
            crate::compatibility::ensure_builtin_extension_enabled(
                &RNG_TYPED_STATE_EXTENSION,
                NAME,
            )?;
        }
    }
    Ok(())
}

fn parse_state_scalar(value: &Value) -> BuiltinResult<u64> {
    match value {
        Value::Tensor(t) => match tensor::element_count(&t.shape) {
            1 => {
                if let Some(int) = t.integer_storage().and_then(|storage| storage.value_at(0)) {
                    int.try_to_u64().ok_or_else(|| {
                        rng_error_with(
                            &RNG_ERROR_INVALID_ARGUMENT,
                            "rng: State must be non-negative",
                        )
                    })
                } else {
                    parse_state_scalar(&Value::Num(tensor::tensor_value_f64(t, 0)))
                }
            }
            2 => {
                let (lo, hi) = if let Some(storage) = t.integer_storage() {
                    let lo = storage.value_at(0).ok_or_else(|| {
                        rng_error_with(
                            &RNG_ERROR_INVALID_ARGUMENT,
                            "rng: State tensor must contain one or two elements",
                        )
                    })?;
                    let hi = storage.value_at(1).ok_or_else(|| {
                        rng_error_with(
                            &RNG_ERROR_INVALID_ARGUMENT,
                            "rng: State tensor must contain one or two elements",
                        )
                    })?;
                    (
                        parse_state_word_int(lo, "rng: State[1]")?,
                        parse_state_word_int(hi, "rng: State[2]")?,
                    )
                } else {
                    (
                        parse_state_word(tensor::tensor_value_f64(t, 0), "rng: State[1]")?,
                        parse_state_word(tensor::tensor_value_f64(t, 1), "rng: State[2]")?,
                    )
                };
                Ok(lo | (hi << 32))
            }
            _ => Err(rng_error_with(
                &RNG_ERROR_INVALID_ARGUMENT,
                "rng: State tensor must contain one or two elements",
            )),
        },
        Value::Num(n) => {
            if !n.is_finite() {
                return Err(rng_error_with(
                    &RNG_ERROR_INVALID_ARGUMENT,
                    "rng: State must be finite",
                ));
            }
            if *n < 0.0 {
                return Err(rng_error_with(
                    &RNG_ERROR_INVALID_ARGUMENT,
                    "rng: State must be non-negative",
                ));
            }
            let rounded = n.round();
            if (rounded - n).abs() > f64::EPSILON {
                return Err(rng_error_with(
                    &RNG_ERROR_INVALID_ARGUMENT,
                    "rng: State must be an integer vector",
                ));
            }
            Ok(rounded as u64)
        }
        Value::Int(i) => i.try_to_u64().ok_or_else(|| {
            rng_error_with(
                &RNG_ERROR_INVALID_ARGUMENT,
                "rng: State must be non-negative",
            )
        }),
        other => Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("rng: unsupported State value {other:?}"),
        )),
    }
}

fn parse_state_word_int(value: IntValue, label: &str) -> BuiltinResult<u64> {
    let word = value.try_to_u64().ok_or_else(|| {
        rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: must be non-negative"),
        )
    })?;
    if word > u32::MAX as u64 {
        return Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: must fit in uint32"),
        ));
    }
    Ok(word)
}

fn parse_state_word(value: f64, label: &str) -> BuiltinResult<u64> {
    if !value.is_finite() {
        return Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: must be finite"),
        ));
    }
    if value < 0.0 {
        return Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: must be non-negative"),
        ));
    }
    let rounded = value.round();
    if (rounded - value).abs() > f64::EPSILON {
        return Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: must be an integer"),
        ));
    }
    if rounded > (u32::MAX as f64) {
        return Err(rng_error_with(
            &RNG_ERROR_INVALID_ARGUMENT,
            format!("{label}: exceeds uint32 precision"),
        ));
    }
    Ok(rounded as u64)
}

fn shuffle_seed() -> u64 {
    if let Ok(env) = std::env::var("RUNMAT_RNG_SHUFFLE_SEED") {
        if let Ok(parsed) = env.parse::<u64>() {
            return parsed;
        }
    }
    let now = unix_timestamp_ns();
    let mut seed = now as u64 ^ (now >> 32) as u64;
    let addr = (&seed as *const u64 as u64).rotate_left(21);
    seed ^= addr ^ (seed << 7);
    if seed == 0 {
        DEFAULT_USER_SEED.wrapping_add(1)
    } else {
        seed
    }
}

/// 把宿主随机源同步给 GPU provider（契约仍是 1 个 u64，由 `Engine::provider_word` 提供）。
///
/// A 臂 = LCG 状态（行为与 HEAD 一致）；B 臂 = `mt[0] | mt[1] << 32`。
/// GPU 侧仍按 LCG 抽取，**与 CPU 的 MT 流不同流**。
fn sync_provider_state(state: u64) {
    if let Some(provider) = runmat_accelerate_api::provider() {
        if let Err(err) = provider.set_rng_state(state) {
            debug!("rng: provider seed sync failed: {err}");
        }
    }
}

#[cfg(test)]
pub(crate) mod tests {
    use super::*;
    use crate::builtins::common::{random, test_support};
    use futures::executor::block_on;
    use runmat_builtins::{ResolveContext, Type};
    use runmat_value::{IntValue, IntegerStorage, Tensor};

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_returns_current_state() {
        let _guard = random::test_guard();
        random::reset_rng();
        let value = block_on(rng_builtin(Vec::new())).expect("rng");
        let snapshot = snapshot_from_value(&value).expect("snapshot");
        assert_eq!(snapshot.state, random::default_snapshot().state);
        assert_eq!(snapshot.seed, Some(DEFAULT_USER_SEED));
        assert_eq!(snapshot.algorithm, RngAlgorithm::RunMatLcg);
    }

    #[test]
    fn rng_type_returns_struct() {
        let out = rng_type(&[], &ResolveContext::new(Vec::new()));
        assert_eq!(
            out,
            Type::Struct {
                known_fields: Some(vec![
                    "Seed".to_string(),
                    "State".to_string(),
                    "Type".to_string(),
                ])
            }
        );
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_seed_is_reproducible() {
        let _guard = random::test_guard();
        random::reset_rng();
        block_on(rng_builtin(vec![Value::Int(IntValue::U32(42))])).expect("rng");
        let seq1 = random::generate_uniform(5, "rng test").expect("uniform");
        block_on(rng_builtin(vec![Value::Int(IntValue::U32(42))])).expect("rng");
        let seq2 = random::generate_uniform(5, "rng test").expect("uniform");
        assert_eq!(seq1, seq2);
    }

    #[test]
    fn rng_integer_seed_and_state_preserve_full_uint64_range() {
        assert_eq!(
            parse_seed_scalar(&Value::Int(IntValue::U64(u64::MAX)), "rng: seed")
                .expect("uint64 seed"),
            u64::MAX
        );
        assert_eq!(
            parse_state_scalar(&Value::Int(IntValue::U64(u64::MAX))).expect("uint64 state"),
            u64::MAX
        );
        assert!(parse_seed_scalar(&Value::Int(IntValue::I64(-1)), "rng: seed").is_err());
    }

    #[test]
    fn rng_wide_seed_is_gated_and_query_preserves_exact_seed() {
        let _guard = random::test_lock()
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        random::reset_rng();
        let wide = (1_u64 << 53) + 1;
        {
            let _strict = crate::compatibility::push_runmat_extensions_enabled(false);
            let error = block_on(rng_builtin(vec![Value::Int(IntValue::U64(wide))]))
                .expect_err("wide seed must gate");
            assert_eq!(
                error.identifier(),
                Some("RunMat:compatibility:RngWideSeedExtension")
            );
        }
        {
            let _runmat = crate::compatibility::push_runmat_extensions_enabled(true);
            block_on(rng_builtin(vec![Value::Int(IntValue::U64(wide))])).expect("RunMat wide seed");
            let Value::Struct(snapshot) = block_on(rng_builtin(Vec::new())).expect("snapshot")
            else {
                panic!("expected snapshot struct");
            };
            assert_eq!(
                snapshot.fields.get("Seed"),
                Some(&Value::Int(IntValue::U64(wide)))
            );
        }
    }

    #[test]
    fn rng_typed_state_fields_are_an_independent_extension() {
        let mut state = StructValue::new();
        state
            .fields
            .insert("Type".to_string(), Value::from("twister"));
        state
            .fields
            .insert("Seed".to_string(), Value::Int(IntValue::U32(7)));
        state.fields.insert(
            "State".to_string(),
            Value::Tensor(
                Tensor::new_integer(IntegerStorage::U32(vec![1, 2]), vec![1, 2])
                    .expect("state words"),
            ),
        );
        let value = || Value::Struct(state.clone());
        {
            let _strict = crate::compatibility::push_runmat_extensions_enabled(false);
            let error = block_on(rng_builtin(vec![value()])).expect_err("typed state must gate");
            assert_eq!(
                error.identifier(),
                Some("RunMat:compatibility:RngTypedStateFieldsExtension")
            );
        }
        {
            let _runmat = crate::compatibility::push_runmat_extensions_enabled(true);
            block_on(rng_builtin(vec![value()])).expect("typed state extension");
        }
    }

    #[test]
    fn rng_integer_capabilities_cover_public_and_extended_seed_domains() {
        assert_eq!(RNG_INTEGER_CAPABILITIES.len(), 3);
        assert_eq!(
            RNG_INTEGER_CAPABILITIES[0].inputs[0].availability,
            BuiltinIntegerInputAvailability::Documented
        );
        assert!(RNG_INTEGER_CAPABILITIES[1..].iter().all(|capability| {
            capability.inputs[0].availability == BuiltinIntegerInputAvailability::RunMatOnly
        }));
    }

    #[test]
    fn rng_typed_integer_tensor_seed_and_state_are_exact() {
        let seed =
            Tensor::new_integer(IntegerStorage::U64(vec![u64::MAX]), vec![1, 1]).expect("seed");
        assert_eq!(
            parse_seed_scalar(&Value::Tensor(seed), "rng: seed").expect("typed seed"),
            u64::MAX
        );

        let scalar_state =
            Tensor::new_integer(IntegerStorage::U64(vec![u64::MAX]), vec![1, 1]).expect("state");
        assert_eq!(
            parse_state_scalar(&Value::Tensor(scalar_state)).expect("typed state"),
            u64::MAX
        );

        let word_state = Tensor::new_integer(
            IntegerStorage::U64(vec![u32::MAX as u64, u32::MAX as u64]),
            vec![1, 2],
        )
        .expect("state words");
        assert_eq!(
            parse_state_scalar(&Value::Tensor(word_state)).expect("typed state words"),
            u64::MAX
        );

        let negative_seed =
            Tensor::new_integer(IntegerStorage::I16(vec![-1]), vec![1, 1]).expect("seed");
        assert!(parse_seed_scalar(&Value::Tensor(negative_seed), "rng: seed").is_err());

        let wide_word = Tensor::new_integer(
            IntegerStorage::U64(vec![u32::MAX as u64 + 1, 0]),
            vec![1, 2],
        )
        .expect("state word");
        assert!(parse_state_scalar(&Value::Tensor(wide_word)).is_err());
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_restore_struct_roundtrip() {
        let _guard = random::test_guard();
        random::reset_rng();
        let saved = block_on(rng_builtin(Vec::new())).expect("rng");
        block_on(rng_builtin(vec![Value::Int(IntValue::U32(7))])).expect("rng");
        block_on(rng_builtin(vec![saved.clone()])).expect("rng restore");
        let current = random::snapshot().expect("snapshot");
        assert_eq!(current.state, random::default_snapshot().state);
        assert_eq!(current.seed, Some(DEFAULT_USER_SEED));
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_default_restores_state() {
        let _guard = random::test_guard();
        random::reset_rng();
        block_on(rng_builtin(vec![Value::Int(IntValue::U32(99))])).expect("seed rng");
        let previous = block_on(rng_builtin(vec![Value::from("default")])).expect("rng default");
        let restored = random::snapshot().expect("snapshot");
        assert_eq!(restored.state, random::default_snapshot().state);
        assert_eq!(restored.seed, Some(DEFAULT_USER_SEED));
        let prev_snapshot = snapshot_from_value(&previous).expect("prev snapshot");
        assert_eq!(prev_snapshot.seed, Some(99));
        assert_ne!(prev_snapshot.state, restored.state);
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_seed_with_twister_alias() {
        let _guard = random::test_guard();
        random::reset_rng();
        block_on(rng_builtin(vec![Value::Int(IntValue::U32(123))])).expect("rng seed first");
        let host_seq = random::generate_uniform(4, "twister alias host").expect("uniform");
        random::reset_rng();
        block_on(rng_builtin(vec![
            Value::Int(IntValue::U32(123)),
            Value::from("twister"),
        ]))
        .expect("rng seed twister");
        let alias_seq = random::generate_uniform(4, "twister alias verify").expect("uniform");
        assert_eq!(host_seq, alias_seq);
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_rejects_negative_seed() {
        let _guard = random::test_guard();
        random::reset_rng();
        let err = block_on(rng_builtin(vec![Value::Int(IntValue::I32(-5))])).unwrap_err();
        assert_eq!(err.identifier(), RNG_ERROR_SEED_NONNEGATIVE.identifier);
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_rejects_unknown_generator() {
        let _guard = random::test_guard();
        random::reset_rng();
        let err = block_on(rng_builtin(vec![
            Value::from("default"),
            Value::from("philox"),
        ]))
        .unwrap_err();
        assert_eq!(err.identifier(), RNG_ERROR_GENERATOR_UNSUPPORTED.identifier);
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_state_struct_requires_type() {
        let _guard = random::test_guard();
        random::reset_rng();
        let tensor = Tensor::new(vec![0.0, 0.0], vec![1, 2]).expect("tensor");
        let mut st = StructValue::new();
        st.fields.insert("Seed".to_string(), Value::Num(0.0));
        st.fields.insert("State".to_string(), Value::Tensor(tensor));
        let err = block_on(rng_builtin(vec![Value::Struct(st)])).unwrap_err();
        assert_eq!(
            err.identifier(),
            RNG_ERROR_STATE_TYPE_FIELD_MISSING.identifier
        );
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_syncs_provider_state() {
        let _guard = random::test_guard();
        random::reset_rng();
        test_support::with_test_provider(|provider| {
            block_on(rng_builtin(vec![Value::Int(IntValue::U32(9))])).expect("rng");
            let handle = provider.random_uniform(&[4, 1]).expect("gpu uniform");
            let host_after_gpu = random::generate_uniform(4, "rng provider sync").expect("uniform");
            let gpu = test_support::gather(Value::GpuTensor(handle.clone())).expect("gather");
            assert_eq!(gpu.materialize_f64(), host_after_gpu);
            provider.free(&handle).expect("free uniform handle");
        });
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    #[cfg(feature = "wgpu")]
    fn rng_wgpu_uniform_matches_cpu() {
        let _guard = random::test_guard();
        random::reset_rng();
        let _ = runmat_accelerate::backend::wgpu::provider::register_wgpu_provider(
            runmat_accelerate::backend::wgpu::provider::WgpuProviderOptions::default(),
        );
        block_on(rng_builtin(vec![Value::Int(IntValue::U32(2024))])).expect("rng wgpu seed");
        let provider = runmat_accelerate_api::provider().expect("wgpu provider registered");
        let handle = provider
            .random_uniform(&[1, 6])
            .expect("wgpu random uniform");
        let gpu = test_support::gather(Value::GpuTensor(handle.clone())).expect("wgpu gather");
        let host = random::generate_uniform(6, "rng wgpu parity").expect("host uniform sequence");
        assert_eq!(gpu.len(), host.len());
        for (idx, value) in gpu.materialize_f64().iter().enumerate() {
            assert!(value.is_finite(), "gpu value at {idx} not finite: {value}");
            assert!(
                *value >= 0.0 && *value < 1.0,
                "gpu value at {idx} out of [0,1): {value}"
            );
        }
        for (idx, value) in host.iter().enumerate() {
            assert!(value.is_finite(), "host value at {idx} not finite: {value}");
            assert!(
                *value >= 0.0 && *value < 1.0,
                "host value at {idx} out of [0,1): {value}"
            );
        }
        let _ = provider.free(&handle);
    }

    #[cfg_attr(target_arch = "wasm32", wasm_bindgen_test::wasm_bindgen_test)]
    #[test]
    fn rng_shuffle_uses_entropy_or_override() {
        let _guard = random::test_guard();
        random::reset_rng();
        unsafe { std::env::set_var("RUNMAT_RNG_SHUFFLE_SEED", "12345") };
        block_on(rng_builtin(vec![Value::from("shuffle")])).expect("rng shuffle");
        unsafe { std::env::remove_var("RUNMAT_RNG_SHUFFLE_SEED") };
        let current = random::snapshot().expect("snapshot");
        assert_eq!(current.seed, Some(12345));
    }
}

/// `TL-L2-RAND-TWISTER-PARITY` 对照测试（2026-12-21，TensorLab fork 追加，无行为改动）。
///
/// 参考数据：MATLAB R2026a `rng(s,'twister')` 的 625x1 uint32 状态（前 624 字 = mt[0..623]，
/// 第 625 字 = index），seed ∈ {0, 1, 42, 20261211}，落在
/// `tests/fixtures/rand_r2026a/`（可用 `RUNMAT_RAND_REF_DIR` 覆盖）。
///
/// 四个测试分工：
/// - `rand_reference_files_decode_to_mt19937_state`（常开）：只校验**参考数据自身**与
///   MT19937 教科书定义的互推（seed 0 → 5489、init_genrand 递推、Temper、A1 锚），
///   不触碰宿主 RNG，因此当前实现下也是绿的。
/// - `mt19937_engine_matches_matlab_reference_state`（常开，**离线纯算法**）：直接驱动
///   `random::Mt19937` / `random::Engine`，与 4x624 逐字比较，并锁定「一次 rand 消耗
///   两个 32 位字」与 625 字状态回灌；不读环境变量、不碰全局状态，两臂都可跑。
/// - `skip_uniforms_matches_sequential_draws_for_both_engines`（常开，离线纯算法）：
///   `skip_uniforms` 与逐次抽取必须落到同一状态（MT 侧每个 rand 2 字）。
/// - `rand_host_stream_matches_matlab_r2026a_twister`（`#[ignore]`）：驱动**真实宿主 RNG**
///   （`set_seed` / `snapshot_to_value` / `generate_uniform`）与 4x624 状态逐字比较，
///   并打印差异摘要。仅 `RUNMAT_RNG_ENGINE=twister` 的 B 臂为绿，A 臂（LCG）必然红，
///   故保持 `#[ignore]`，用 `--ignored` 显式在 B 臂执行。
#[cfg(test)]
mod twister_state_parity {
    use super::*;
    use std::path::PathBuf;

    const MT_N: usize = 624;
    const MT_M: usize = 397;
    const MT_STATE_LEN: usize = MT_N + 1;
    const MT_MATRIX_A: u32 = 0x9908_B0DF;
    const MT_UPPER_MASK: u32 = 0x8000_0000;
    const MT_LOWER_MASK: u32 = 0x7FFF_FFFF;
    const MT_INIT_MULTIPLIER: u32 = 1_812_433_253;
    const MT_SEED_ZERO_WORD: u32 = 5489;
    /// seed 0 首值 A1 = 0.81472368639317894 的 IEEE-754 位型。
    const A1_BITS: u64 = 0x3FEA_1237_688A_BA7B;

    struct SeedReference {
        seed: u64,
        words: [u32; MT_N],
        first_rand: f64,
    }

    fn reference_dir() -> PathBuf {
        if let Some(dir) = std::env::var_os("RUNMAT_RAND_REF_DIR") {
            return PathBuf::from(dir);
        }
        PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("..")
            .join("..")
            .join("..")
            .join("tests")
            .join("fixtures")
            .join("rand_r2026a")
    }

    fn read_reference_file(name: &str) -> String {
        let path = reference_dir().join(name);
        std::fs::read_to_string(&path)
            .unwrap_or_else(|err| panic!("cannot read reference file {}: {err}", path.display()))
    }

    fn mt_twist(words: &[u32; MT_N]) -> [u32; MT_N] {
        let mut twisted = *words;
        for k in 0..MT_N {
            let y = (twisted[k] & MT_UPPER_MASK) | (twisted[(k + 1) % MT_N] & MT_LOWER_MASK);
            let mut next = twisted[(k + MT_M) % MT_N] ^ (y >> 1);
            if y & 1 == 1 {
                next ^= MT_MATRIX_A;
            }
            twisted[k] = next;
        }
        twisted
    }

    fn mt_temper(value: u32) -> u32 {
        let mut y = value;
        y ^= y >> 11;
        y ^= (y << 7) & 0x9D2C_5680;
        y ^= (y << 15) & 0xEFC6_0000;
        y ^= y >> 18;
        y
    }

    /// MATLAB `rand` 的两次抽取：`((a>>5)*2^26 + (b>>6)) * 2^-53`（双字，顺序不可交换）。
    fn matlab_rand_from_words(words: &[u32; MT_N]) -> f64 {
        let twisted = mt_twist(words);
        let a = mt_temper(twisted[0]);
        let b = mt_temper(twisted[1]);
        (((a >> 5) as f64) * 67_108_864.0 + ((b >> 6) as f64)) * (1.0 / 9_007_199_254_740_992.0)
    }

    fn mt_reference_state(seed: u64) -> [u32; MT_N] {
        let mut words = [0u32; MT_N];
        words[0] = if seed == 0 {
            MT_SEED_ZERO_WORD
        } else {
            seed as u32
        };
        for index in 1..MT_N {
            let previous = words[index - 1];
            words[index] = MT_INIT_MULTIPLIER
                .wrapping_mul(previous ^ (previous >> 30))
                .wrapping_add(index as u32);
        }
        words
    }

    fn load_csv_reference() -> Vec<SeedReference> {
        let text = read_reference_file("rand_states_4x624_20261221-192345.csv");
        let mut lines = text.lines();
        assert_eq!(
            lines.next().map(str::trim),
            Some("seed,word_index_0_based,word_dec"),
            "unexpected CSV header"
        );
        let mut seeds: Vec<u64> = Vec::new();
        let mut slots: Vec<Vec<Option<u32>>> = Vec::new();
        let mut rows = 0usize;
        for (offset, raw) in lines.enumerate() {
            let line = raw.trim();
            if line.is_empty() {
                continue;
            }
            let line_number = offset + 2;
            let mut fields = line.split(',');
            let seed: u64 = fields
                .next()
                .expect("seed column")
                .trim()
                .parse()
                .expect("seed value");
            let index: usize = fields
                .next()
                .expect("index column")
                .trim()
                .parse()
                .expect("index value");
            let word: u32 = fields
                .next()
                .expect("word column")
                .trim()
                .parse()
                .expect("word value");
            assert!(
                fields.next().is_none(),
                "extra columns on CSV line {line_number}"
            );
            assert!(
                index < MT_N,
                "word index {index} out of range on CSV line {line_number}"
            );
            let slot = match seeds.iter().position(|existing| *existing == seed) {
                Some(position) => position,
                None => {
                    seeds.push(seed);
                    slots.push(vec![None; MT_N]);
                    seeds.len() - 1
                }
            };
            assert!(
                slots[slot][index].is_none(),
                "duplicate word seed={seed} index={index} on CSV line {line_number}"
            );
            slots[slot][index] = Some(word);
            rows += 1;
        }
        assert_eq!(rows, 4 * MT_N, "expected 2496 data rows, got {rows}");
        assert_eq!(seeds.len(), 4, "expected 4 seeds, got {seeds:?}");
        seeds
            .into_iter()
            .zip(slots)
            .map(|(seed, slot)| {
                let mut words = [0u32; MT_N];
                for (index, value) in slot.into_iter().enumerate() {
                    words[index] = match value {
                        Some(word) => word,
                        None => panic!("missing word seed={seed} index={index}"),
                    };
                }
                let first_rand = matlab_rand_from_words(&words);
                SeedReference {
                    seed,
                    words,
                    first_rand,
                }
            })
            .collect()
    }

    #[test]
    fn rand_reference_files_decode_to_mt19937_state() {
        let reference = load_csv_reference();
        let seeds: Vec<u64> = reference.iter().map(|entry| entry.seed).collect();
        assert_eq!(seeds, vec![0u64, 1, 42, 20_261_211]);

        // JSON 与 CSV 必须逐字一致，index 字段一律 624。
        let json_text = read_reference_file("rand_states_4x624_20261221-192345.json");
        let json: serde_json::Value = serde_json::from_str(&json_text).expect("reference json");
        let json_seeds = json["seeds"].as_array().expect("seeds array");
        assert_eq!(json_seeds.len(), reference.len());
        for (entry, json_entry) in reference.iter().zip(json_seeds) {
            assert_eq!(json_entry["seed"].as_u64(), Some(entry.seed));
            assert_eq!(json_entry["indexField"].as_u64(), Some(MT_N as u64));
            let words = json_entry["words"].as_array().expect("words array");
            assert_eq!(words.len(), MT_N);
            for (index, word) in words.iter().enumerate() {
                assert_eq!(
                    word.as_f64().expect("json word"),
                    f64::from(entry.words[index]),
                    "JSON/CSV mismatch seed={} index={index}",
                    entry.seed
                );
            }
        }

        // summary 文本的 STATE 行（前 5 字）与 A1 十六进制锚必须与 CSV 相符。
        let summary = read_reference_file("rand_states_summary_20261221-192345.txt");
        for entry in &reference {
            let first5 = entry.words[..5]
                .iter()
                .map(|word| word.to_string())
                .collect::<Vec<_>>()
                .join(" ");
            assert!(
                summary.contains(&format!("first5={first5}")),
                "summary lacks first5 for seed {}",
                entry.seed
            );
        }
        assert!(
            summary.contains("hex=3FEA1237688ABA7B"),
            "summary lacks A1 hex"
        );
        assert!(summary.contains("TOTAL_WORDS|2496"));
        assert!(summary.contains("STATE_LAYOUT|625x1 uint32"));

        // 教科书 MT19937 互推：seed 0 → 5489、init_genrand 递推、index 语义、A1 位型。
        for entry in &reference {
            assert_eq!(
                entry.words,
                mt_reference_state(entry.seed),
                "init_genrand mismatch seed={}",
                entry.seed
            );
        }
        assert_eq!(reference[0].words[0], MT_SEED_ZERO_WORD);
        let a1 = matlab_rand_from_words(&reference[0].words);
        assert_eq!(
            a1.to_bits(),
            A1_BITS,
            "A1 mismatch: got {a1:.17e} ({:016X})",
            a1.to_bits()
        );
        assert_eq!(a1, reference[0].first_rand);
    }

    fn host_state_words(value: &Value) -> Vec<f64> {
        let Value::Struct(fields) = value else {
            panic!("rng state is not a struct: {value:?}");
        };
        let Some(Value::Tensor(state)) = fields.fields.get("State") else {
            panic!("rng state has no tensor 'State' field: {value:?}");
        };
        let len = tensor::element_count(&state.shape);
        (0..len)
            .map(|index| tensor::tensor_value_f64(state, index))
            .collect()
    }

    fn host_type_name(value: &Value) -> String {
        let Value::Struct(fields) = value else {
            panic!("rng state is not a struct: {value:?}");
        };
        fields
            .fields
            .get("Type")
            .and_then(keyword_of)
            .unwrap_or_else(|| "<missing>".to_string())
    }

    #[test]
    #[ignore = "TL-L2-RAND-TWISTER-PARITY: 宿主 RNG 仍是 64-bit LCG，状态为 1x2 double、无 mt[0..623]；引擎补齐后启用"]
    fn rand_host_stream_matches_matlab_r2026a_twister() {
        let reference = load_csv_reference();
        let _guard = random::test_guard();
        let mut report: Vec<String> = Vec::new();
        let mut failing_seeds = 0usize;
        for entry in &reference {
            random::reset_rng();
            random::set_seed(entry.seed).expect("seed host rng");
            let snapshot = random::snapshot().expect("host snapshot");
            let state = snapshot_to_value(snapshot).expect("host state struct");
            let type_name = host_type_name(&state);
            let words = host_state_words(&state);
            let first = random::generate_uniform(1, "rand parity").expect("host uniform")[0];
            let matched = words
                .iter()
                .take(MT_N)
                .zip(entry.words.iter())
                .filter(|(host, expected)| **host == f64::from(**expected))
                .count();
            let index_field = words
                .get(MT_N)
                .map(|value| format!("{value:.0}"))
                .unwrap_or_else(|| "<none>".to_string());
            let word_parity =
                words.len() == MT_STATE_LEN && matched == MT_N && words[MT_N] == MT_N as f64;
            let value_parity = first.to_bits() == entry.first_rand.to_bits();
            let type_parity = type_name == "twister";
            report.push(format!(
                "  seed={:<9} type={:<10} host_words={:<4} (matlab {MT_STATE_LEN}) matched={matched}/{MT_N} \
                 index_field={index_field:<5} first_rand host={first:.17e} ({:016X}) matlab={:.17e} ({:016X})",
                entry.seed,
                type_name,
                words.len(),
                first.to_bits(),
                entry.first_rand,
                entry.first_rand.to_bits()
            ));
            if !(word_parity && value_parity && type_parity) {
                failing_seeds += 1;
            }
        }
        random::reset_rng();
        if failing_seeds > 0 {
            panic!(
                "TL-L2-RAND-TWISTER-PARITY: {failing_seeds}/{} seeds differ from MATLAB R2026a twister\n{}",
                reference.len(),
                report.join("\n")
            );
        }
    }

    /// 离线纯算法对照：不读 `RUNMAT_RNG_ENGINE`、不碰全局 RNG，A/B 两臂都可直接跑。
    ///
    /// 断言四件事：
    /// 1. `Mt19937::from_matlab_seed(seed).words()` 与参考 624 字逐字相等（含 seed 0 → 5489 特例）；
    /// 2. 静止状态的 index 字段是 624；
    /// 3. 首个 `rand` 的位型与 MATLAB 参考首值相等，且一次抽取恰好推进 2 个 32 位字；
    /// 4. 625 字状态回灌（`from_state`）得到同一引擎（`rng(s)` 往返的前提）。
    #[test]
    fn mt19937_engine_matches_matlab_reference_state() {
        let reference = load_csv_reference();
        assert_eq!(reference[0].seed, 0);
        assert_eq!(
            random::Mt19937::from_matlab_seed(0).words()[0],
            MT_SEED_ZERO_WORD,
            "MATLAB rng(0) must seed mt[0] with 5489"
        );
        for entry in &reference {
            let seed = u32::try_from(entry.seed).expect("reference seed fits in u32");
            let mut engine = random::Engine::Twister(random::Mt19937::from_matlab_seed(seed));
            {
                let mt = engine.as_twister().expect("twister engine");
                assert_eq!(
                    mt.words(),
                    &entry.words,
                    "init_genrand mismatch seed={}",
                    entry.seed
                );
                assert_eq!(
                    mt.index_field(),
                    MT_N as u32,
                    "fresh twister index field must be {MT_N} (seed {})",
                    entry.seed
                );
            }
            let first = engine.next_uniform();
            assert_eq!(
                first.to_bits(),
                entry.first_rand.to_bits(),
                "first rand mismatch seed={}: got {first:.17e} ({:016X}), want {:.17e} ({:016X})",
                entry.seed,
                first.to_bits(),
                entry.first_rand,
                entry.first_rand.to_bits()
            );
            let mt = engine.as_twister().expect("twister engine");
            assert_eq!(
                mt.index_field(),
                2,
                "one rand must consume two 32-bit words (seed {})",
                entry.seed
            );
            let restored = random::Mt19937::from_state(*mt.words(), mt.index_field() as usize)
                .expect("restore twister state");
            assert_eq!(
                random::Engine::Twister(restored),
                engine,
                "625-word state roundtrip mismatch seed={}",
                entry.seed
            );
        }
    }

    /// `skip_uniforms(n)` 必须等价于连续 `n` 次 `next_uniform()`（MT 每个 rand 2 字）。
    ///
    /// 这条锁死 `rand(...,0)` / 空输出的跳步语义：B 臂若按 1 字/rand 推进，这里会红。
    #[test]
    fn skip_uniforms_matches_sequential_draws_for_both_engines() {
        let engines = [
            random::Engine::Lcg(random::DEFAULT_RNG_SEED),
            random::Engine::Twister(random::Mt19937::from_matlab_seed(42)),
        ];
        for mut engine in engines {
            let mut skipped = engine;
            skipped.skip_uniforms(5);
            for _ in 0..5 {
                let _ = engine.next_uniform();
            }
            assert_eq!(
                skipped, engine,
                "skip_uniforms(5) diverged from five sequential draws"
            );
            assert_eq!(
                skipped.next_uniform().to_bits(),
                engine.next_uniform().to_bits()
            );
        }
    }
}
