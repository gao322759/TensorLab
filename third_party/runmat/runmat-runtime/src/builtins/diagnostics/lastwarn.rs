//! `lastwarn` builtin: read / set the runtime warning state.
//!
//! MATLAB semantics (R2026a, measured):
//! - `msg = lastwarn()` / `[msg, id] = lastwarn()` read the recorded warning.
//! - `lastwarn(newMsg)` sets the message and **clears the identifier**, and returns the
//!   previously recorded message (and identifier, when two outputs are requested).
//! - `lastwarn(newMsg, newId)` sets both.
//! - Message / identifier must be text scalars (char row vector or string scalar).
//! - Outputs are **char**, never `string`: a non-empty value is `1xN`, and the EMPTY
//!   record is `0x0` — `size=[0 0]`, `numel=0`, `isempty=1`, `class=char`. Measured on
//!   R2026a `26.1.0.3203278` in both states (never warned / set-then-cleared); see
//!   `docs/review/2026-12-11-l2-l7-lastwarn-wire/`.
//!
//! The record itself lives in `WarningManager::last_warning` (see `warning.rs`); this
//! builtin only exposes it. `last_warning` is an **`(identifier, message)`** pair — the
//! order `WarningManager::record_last` writes — so both ends of the wire must agree on
//! it. A mismatch here is invisible when set and get share the same mistake, so the only
//! broken cells are the ones the warning pipeline recorded. See
//! `docs/review/2026-12-11-l2-l7-lastwarn-wire/REPORT.md`.

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, Value};

use crate::builtins::diagnostics::warning::{last_warning_snapshot, replace_last_warning};
use crate::{build_runtime_error, BuiltinResult, RuntimeError};

const BUILTIN_NAME: &str = "lastwarn";

const LASTWARN_ERROR_TOO_MANY_INPUTS: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.LASTWARN.TOO_MANY_INPUTS",
    identifier: Some("RunMat:TooManyInputs"),
    when: "lastwarn is called with more than two input arguments.",
    message: "lastwarn: too many input arguments",
};

const LASTWARN_ERROR_TOO_MANY_OUTPUTS: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.LASTWARN.TOO_MANY_OUTPUTS",
    identifier: Some("RunMat:TooManyOutputs"),
    when: "lastwarn is called with more than two output arguments.",
    message: "lastwarn: too many output arguments",
};

const LASTWARN_ERROR_INVALID_INPUT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.LASTWARN.INVALID_INPUT",
    identifier: Some("RunMat:lastwarn:InvalidInput"),
    when: "The message text or identifier argument is not a text scalar.",
    message: "lastwarn: message text must be a text scalar",
};

const LASTWARN_ERRORS: [BuiltinErrorDescriptor; 3] = [
    LASTWARN_ERROR_TOO_MANY_INPUTS,
    LASTWARN_ERROR_TOO_MANY_OUTPUTS,
    LASTWARN_ERROR_INVALID_INPUT,
];

const LASTWARN_INPUTS_NONE: [BuiltinParamDescriptor; 0] = [];

const LASTWARN_INPUTS_MESSAGE: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "msg",
    ty: BuiltinParamType::StringScalar,
    arity: BuiltinParamArity::Optional,
    default: None,
    description: "New warning message text; setting it clears the identifier.",
}];

const LASTWARN_INPUTS_MESSAGE_ID: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "msg",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "New warning message text.",
    },
    BuiltinParamDescriptor {
        name: "id",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "New warning identifier.",
    },
];

const LASTWARN_OUTPUTS: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "msg",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Warning message recorded before this call.",
    },
    BuiltinParamDescriptor {
        name: "id",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Warning identifier recorded before this call.",
    },
];

const LASTWARN_SIGNATURES: [BuiltinSignatureDescriptor; 3] = [
    BuiltinSignatureDescriptor {
        label: "[msg, id] = lastwarn()",
        inputs: &LASTWARN_INPUTS_NONE,
        outputs: &LASTWARN_OUTPUTS,
    },
    BuiltinSignatureDescriptor {
        label: "prev = lastwarn(msg)",
        inputs: &LASTWARN_INPUTS_MESSAGE,
        outputs: &LASTWARN_OUTPUTS,
    },
    BuiltinSignatureDescriptor {
        label: "prev = lastwarn(msg, id)",
        inputs: &LASTWARN_INPUTS_MESSAGE_ID,
        outputs: &LASTWARN_OUTPUTS,
    },
];

pub const LASTWARN_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &LASTWARN_SIGNATURES,
    output_mode: BuiltinOutputMode::ByRequestedOutputCount,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &LASTWARN_ERRORS,
};

fn lastwarn_error(
    descriptor: &'static BuiltinErrorDescriptor,
    message: impl Into<String>,
) -> RuntimeError {
    let mut builder = build_runtime_error(message.into()).with_builtin(BUILTIN_NAME);
    if let Some(identifier) = descriptor.identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

/// Accept only text scalars (char row vector or scalar string); rejects numeric input.
fn text_scalar(context: &str, value: &Value) -> BuiltinResult<String> {
    match value {
        Value::String(text) => Ok(text.clone()),
        Value::CharArray(chars) if chars.rows == 1 => Ok(chars.data.iter().collect()),
        Value::StringArray(array) if array.data.len() == 1 => Ok(array.data[0].clone()),
        Value::CharArray(_) => Err(lastwarn_error(
            &LASTWARN_ERROR_INVALID_INPUT,
            format!("{context}: message text must be a 1-by-N char array"),
        )),
        Value::StringArray(_) => Err(lastwarn_error(
            &LASTWARN_ERROR_INVALID_INPUT,
            format!("{context}: message text must be a string scalar"),
        )),
        other => Err(lastwarn_error(
            &LASTWARN_ERROR_INVALID_INPUT,
            format!("{context}: message text must be a text scalar, got {other:?}"),
        )),
    }
}

/// Build the `(identifier, message)` record from two text scalars.
///
/// The pair order MUST match `WarningManager::last_warning` / `record_last` (see
/// `warning.rs`): `identifier` first. Swapping it here is only detectable through values
/// that the warning pipeline recorded — a set/get pair written with the same mistake
/// still round-trips.
fn normalize_lastwarning(message: String, identifier: String) -> Option<(String, String)> {
    if message.is_empty() && identifier.is_empty() {
        None
    } else {
        Some((identifier, message))
    }
}

/// R2026a form of a recorded text scalar: a char array, and the EMPTY record is `0x0`
/// (`numel` 0, `isempty` true, `class` char) — not `1x0` and not `string`.
fn char_value(text: &str) -> Value {
    if text.is_empty() {
        Value::CharArray(
            CharArray::new_with_shape(Vec::new(), vec![0, 0])
                .expect("an empty char shape is always self-consistent"),
        )
    } else {
        Value::CharArray(CharArray::new_row(text))
    }
}

#[runtime_builtin(
    name = "lastwarn",
    category = "diagnostics",
    summary = "Query or set the last warning message and identifier.",
    keywords = "lastwarn,warning,diagnostics,state,message,identifier",
    accel = "metadata",
    sink = true,
    suppress_auto_output = true,
    descriptor(crate::builtins::diagnostics::lastwarn::LASTWARN_DESCRIPTOR),
    builtin_path = "crate::builtins::diagnostics::lastwarn"
)]
fn lastwarn_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    let requested = crate::output_count::current_output_count().unwrap_or(1);
    if requested > 2 {
        return Err(lastwarn_error(
            &LASTWARN_ERROR_TOO_MANY_OUTPUTS,
            "lastwarn: too many output arguments",
        ));
    }
    if args.len() > 2 {
        return Err(lastwarn_error(
            &LASTWARN_ERROR_TOO_MANY_INPUTS,
            "lastwarn: too many input arguments",
        ));
    }

    let previous = match args.len() {
        0 => last_warning_snapshot(),
        1 => {
            let message = text_scalar("lastwarn", &args[0])?;
            replace_last_warning(normalize_lastwarning(message, String::new()))
        }
        _ => {
            let message = text_scalar("lastwarn", &args[0])?;
            let identifier = text_scalar("lastwarn", &args[1])?;
            replace_last_warning(normalize_lastwarning(message, identifier))
        }
    };

    // `last_warning` is an `(identifier, message)` pair; destructure in that order.
    let (previous_identifier, previous_message) = previous.unwrap_or_default();
    match requested {
        0 => Ok(Value::OutputList(Vec::new())),
        1 => Ok(char_value(&previous_message)),
        _ => Ok(Value::OutputList(vec![
            char_value(&previous_message),
            char_value(&previous_identifier),
        ])),
    }
}
