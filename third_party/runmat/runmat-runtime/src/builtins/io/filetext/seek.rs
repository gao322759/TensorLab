//! MATLAB-compatible `fseek`, `ftell`, and `ferror` builtins.
//!
//! These operate on the shared file handles created by `fopen` and keep the
//! position in the underlying `runmat_filesystem::File`. Documented gaps:
//! bit-level seek origins other than `bof`/`cof`/`eof`, and rich I/O error
//! reporting (errors surface as runtime errors, so `ferror` reports the
//! cleared `['', 0]` state).

use std::io::{Seek, SeekFrom};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor, Type,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, Value};

use crate::builtins::io::filetext::helpers::extract_scalar_string;
use crate::builtins::io::filetext::registry;
use crate::{build_runtime_error, gather_if_needed_async, BuiltinResult, RuntimeError};

const FSEEK_NAME: &str = "fseek";
const FTELL_NAME: &str = "ftell";
const FERROR_NAME: &str = "ferror";

const ERROR_BAD_FID: &str = "invalid file identifier. Use fopen to generate a valid file ID.";
const ERROR_BAD_ORIGIN: &str = "origin must be 'bof', 'cof', or 'eof'";

const OUT_POSITION: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "position",
    ty: BuiltinParamType::NumericScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "File position or seek status.",
}];
const OUT_STATUS: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "status",
    ty: BuiltinParamType::NumericScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "0 on success, -1 on failure.",
}];
const OUT_FERROR: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "message",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Last file I/O error message.",
    },
    BuiltinParamDescriptor {
        name: "errnum",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Last file I/O error number.",
    },
];

const FSEEK_INPUTS: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "fid",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "File identifier opened by fopen.",
    },
    BuiltinParamDescriptor {
        name: "offset",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Integer byte offset.",
    },
    BuiltinParamDescriptor {
        name: "origin",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "'bof', 'cof', or 'eof'.",
    },
];
const FID_INPUT: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "fid",
    ty: BuiltinParamType::NumericScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "File identifier opened by fopen.",
}];

const FSEEK_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "status = fseek(fid, offset, origin)",
    inputs: &FSEEK_INPUTS,
    outputs: &OUT_STATUS,
}];
const FTELL_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "position = ftell(fid)",
    inputs: &FID_INPUT,
    outputs: &OUT_POSITION,
}];
const FERROR_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "[message, errnum] = ferror(fid)",
    inputs: &FID_INPUT,
    outputs: &OUT_FERROR,
}];

const FSEEK_ERROR: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.FSEEK.ERROR",
    identifier: Some("RunMat:fseek:InvalidArgument"),
    when: "The identifier, offset, or origin is malformed, or the handle is closed.",
    message: "fseek: invalid argument",
};
const FTELL_ERROR: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.FTELL.ERROR",
    identifier: Some("RunMat:ftell:InvalidArgument"),
    when: "The identifier is malformed or the handle is closed.",
    message: "ftell: invalid argument",
};
const FERROR_ERROR: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.FERROR.ERROR",
    identifier: Some("RunMat:ferror:InvalidArgument"),
    when: "The identifier is malformed or the handle is closed.",
    message: "ferror: invalid argument",
};
const FSEEK_ERRORS: [BuiltinErrorDescriptor; 1] = [FSEEK_ERROR];
const FTELL_ERRORS: [BuiltinErrorDescriptor; 1] = [FTELL_ERROR];
const FERROR_ERRORS: [BuiltinErrorDescriptor; 1] = [FERROR_ERROR];

pub const FSEEK_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &FSEEK_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &FSEEK_ERRORS,
};
pub const FTELL_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &FTELL_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &FTELL_ERRORS,
};
pub const FERROR_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &FERROR_SIGNATURES,
    output_mode: BuiltinOutputMode::ByRequestedOutputCount,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &FERROR_ERRORS,
};

fn seek_error(
    builtin: &'static str,
    error: &'static BuiltinErrorDescriptor,
    message: impl Into<String>,
) -> RuntimeError {
    let mut builder = build_runtime_error(message).with_builtin(builtin);
    if let Some(identifier) = error.identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

fn map_control_flow(builtin: &'static str, err: RuntimeError) -> RuntimeError {
    let identifier = err.identifier().map(|value| value.to_string());
    let message = err.message().to_string();
    let mut builder = build_runtime_error(message)
        .with_builtin(builtin)
        .with_source(err);
    if let Some(identifier) = identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

pub(crate) fn seek_type_resolver(
    _args: &[runmat_builtins::Type],
    _ctx: &runmat_builtins::ResolveContext,
) -> Type {
    Type::Unknown
}

fn parse_fid(value: &Value, builtin: &'static str, error: &'static BuiltinErrorDescriptor) -> BuiltinResult<i32> {
    let raw = match value {
        Value::Num(n) => *n,
        Value::Bool(b) => {
            if *b {
                1.0
            } else {
                0.0
            }
        }
        Value::Int(int) => int.to_f64(),
        Value::Tensor(t) if t.len() == 1 => t.materialize_f64()[0],
        Value::LogicalArray(a) if a.data.len() == 1 => {
            if a.data[0] != 0 {
                1.0
            } else {
                0.0
            }
        }
        _ => {
            return Err(seek_error(
                builtin,
                error,
                format!("{builtin}: file identifier must be a numeric scalar"),
            ))
        }
    };
    if !raw.is_finite() || raw.fract() != 0.0 {
        return Err(seek_error(
            builtin,
            error,
            format!("{builtin}: file identifier must be an integer"),
        ));
    }
    if raw < i32::MIN as f64 || raw > i32::MAX as f64 {
        return Err(seek_error(
            builtin,
            error,
            format!("{builtin}: file identifier is out of range"),
        ));
    }
    Ok(raw as i32)
}

fn parse_integer(value: &Value, builtin: &'static str, label: &str) -> BuiltinResult<i64> {
    let raw = match value {
        Value::Num(n) => *n,
        Value::Bool(b) => {
            if *b {
                1.0
            } else {
                0.0
            }
        }
        Value::Int(int) => int.to_f64(),
        Value::Tensor(t) if t.len() == 1 => t.materialize_f64()[0],
        _ => {
            return Err(seek_error(
                builtin,
                &FSEEK_ERROR,
                format!("{builtin}: {label} must be a numeric scalar"),
            ))
        }
    };
    if !raw.is_finite() || raw.fract() != 0.0 {
        return Err(seek_error(
            builtin,
            &FSEEK_ERROR,
            format!("{builtin}: {label} must be an integer"),
        ));
    }
    if raw < i64::MIN as f64 || raw > i64::MAX as f64 {
        return Err(seek_error(
            builtin,
            &FSEEK_ERROR,
            format!("{builtin}: {label} is out of range"),
        ));
    }
    Ok(raw as i64)
}

async fn gather(value: &Value, builtin: &'static str) -> BuiltinResult<Value> {
    gather_if_needed_async(value)
        .await
        .map_err(|err| map_control_flow(builtin, err))
}

#[runtime_builtin(
    name = "fseek",
    category = "io/filetext",
    summary = "Set the file position indicator.",
    keywords = "fseek,file,seek,position,io,file identifier",
    accel = "cpu",
    type_resolver(crate::builtins::io::filetext::seek::seek_type_resolver),
    descriptor(crate::builtins::io::filetext::seek::FSEEK_DESCRIPTOR),
    builtin_path = "crate::builtins::io::filetext::seek"
)]
async fn fseek_builtin(fid: Value, offset: Value, origin: Value) -> BuiltinResult<Value> {
    let fid_value = gather(&fid, FSEEK_NAME).await?;
    let offset_value = gather(&offset, FSEEK_NAME).await?;
    let origin_value = gather(&origin, FSEEK_NAME).await?;
    let fid = parse_fid(&fid_value, FSEEK_NAME, &FSEEK_ERROR)?;
    if fid < 0 {
        return Err(seek_error(
            FSEEK_NAME,
            &FSEEK_ERROR,
            "fseek: file identifier must be non-negative",
        ));
    }
    let offset = parse_integer(&offset_value, FSEEK_NAME, "offset")?;
    let origin = extract_scalar_string(&origin_value).ok_or_else(|| {
        seek_error(
            FSEEK_NAME,
            &FSEEK_ERROR,
            format!("fseek: {ERROR_BAD_ORIGIN}"),
        )
    })?;
    let origin = origin.trim().to_ascii_lowercase();
    if fid < 3 {
        return Ok(Value::Num(-1.0));
    }
    let handle = registry::shared_handle(fid).ok_or_else(|| {
        seek_error(FSEEK_NAME, &FSEEK_ERROR, format!("fseek: {ERROR_BAD_FID}"))
    })?;
    let mut guard = handle.lock().map_err(|_| {
        seek_error(
            FSEEK_NAME,
            &FSEEK_ERROR,
            "fseek: failed to lock file handle",
        )
    })?;
    let file = guard.as_mut().ok_or_else(|| {
        seek_error(FSEEK_NAME, &FSEEK_ERROR, format!("fseek: {ERROR_BAD_FID}"))
    })?;
    let status = match seek_position(file, offset, &origin) {
        Ok(()) => 0.0,
        Err(SeekOutcome::BadOrigin) => {
            return Err(seek_error(
                FSEEK_NAME,
                &FSEEK_ERROR,
                format!("fseek: {ERROR_BAD_ORIGIN}"),
            ))
        }
        Err(SeekOutcome::OutOfRange) => -1.0,
        Err(SeekOutcome::Io) => -1.0,
    };
    if status == 0.0 {
        registry::clear_eof_encountered(fid);
    }
    Ok(Value::Num(status))
}

enum SeekOutcome {
    BadOrigin,
    OutOfRange,
    Io,
}

fn seek_position(
    file: &mut runmat_filesystem::File,
    offset: i64,
    origin: &str,
) -> Result<(), SeekOutcome> {
    let original = file.stream_position().map_err(|_| SeekOutcome::Io)? as i64;
    let size = file.seek(SeekFrom::End(0)).map_err(|_| SeekOutcome::Io)? as i64;
    let base = match origin {
        "bof" => 0i64,
        "cof" => original,
        "eof" => size,
        _ => {
            let _ = file.seek(SeekFrom::Start(original as u64));
            return Err(SeekOutcome::BadOrigin);
        }
    };
    let target = match base.checked_add(offset) {
        Some(target) => target,
        None => {
            let _ = file.seek(SeekFrom::Start(original as u64));
            return Err(SeekOutcome::OutOfRange);
        }
    };
    if target < 0 || target > size {
        let _ = file.seek(SeekFrom::Start(original as u64));
        return Err(SeekOutcome::OutOfRange);
    }
    file.seek(SeekFrom::Start(target as u64))
        .map_err(|_| SeekOutcome::Io)?;
    Ok(())
}

#[runtime_builtin(
    name = "ftell",
    category = "io/filetext",
    summary = "Current file position indicator.",
    keywords = "ftell,file,position,io,file identifier",
    accel = "cpu",
    type_resolver(crate::builtins::io::filetext::seek::seek_type_resolver),
    descriptor(crate::builtins::io::filetext::seek::FTELL_DESCRIPTOR),
    builtin_path = "crate::builtins::io::filetext::seek"
)]
async fn ftell_builtin(fid: Value) -> BuiltinResult<Value> {
    let fid_value = gather(&fid, FTELL_NAME).await?;
    let fid = parse_fid(&fid_value, FTELL_NAME, &FTELL_ERROR)?;
    if fid < 0 {
        return Err(seek_error(
            FTELL_NAME,
            &FTELL_ERROR,
            "ftell: file identifier must be non-negative",
        ));
    }
    if fid < 3 {
        return Ok(Value::Num(-1.0));
    }
    let handle = registry::shared_handle(fid).ok_or_else(|| {
        seek_error(FTELL_NAME, &FTELL_ERROR, format!("ftell: {ERROR_BAD_FID}"))
    })?;
    let mut guard = handle.lock().map_err(|_| {
        seek_error(
            FTELL_NAME,
            &FTELL_ERROR,
            "ftell: failed to lock file handle",
        )
    })?;
    let file = guard.as_mut().ok_or_else(|| {
        seek_error(FTELL_NAME, &FTELL_ERROR, format!("ftell: {ERROR_BAD_FID}"))
    })?;
    let position = file.stream_position().map_err(|_| {
        seek_error(FTELL_NAME, &FTELL_ERROR, "ftell: failed to read position")
    })?;
    Ok(Value::Num(position as f64))
}

#[runtime_builtin(
    name = "ferror",
    category = "io/filetext",
    summary = "Query the file I/O error state.",
    keywords = "ferror,file,error,io,file identifier",
    accel = "cpu",
    type_resolver(crate::builtins::io::filetext::seek::seek_type_resolver),
    descriptor(crate::builtins::io::filetext::seek::FERROR_DESCRIPTOR),
    builtin_path = "crate::builtins::io::filetext::seek"
)]
async fn ferror_builtin(fid: Value) -> BuiltinResult<Value> {
    let fid_value = gather(&fid, FERROR_NAME).await?;
    let fid = parse_fid(&fid_value, FERROR_NAME, &FERROR_ERROR)?;
    if fid < 0 {
        return Err(seek_error(
            FERROR_NAME,
            &FERROR_ERROR,
            "ferror: file identifier must be non-negative",
        ));
    }
    if fid >= 3 && registry::shared_handle(fid).is_none() {
        return Err(seek_error(
            FERROR_NAME,
            &FERROR_ERROR,
            format!("ferror: {ERROR_BAD_FID}"),
        ));
    }
    let message = Value::CharArray(CharArray::new(Vec::new(), 0, 0).map_err(|detail| {
        seek_error(FERROR_NAME, &FERROR_ERROR, detail)
    })?);
    // MATLAB reports errnum = -4 once a read has run into end-of-file; the
    // localized message text itself is not reproduced (documented gap).
    let errnum_value = if fid >= 3 && registry::eof_encountered(fid).unwrap_or(false) {
        -4.0
    } else {
        0.0
    };
    let errnum = Value::Num(errnum_value);
    match crate::output_count::current_output_count() {
        None => Ok(message),
        Some(0) => Ok(Value::OutputList(Vec::new())),
        Some(1) => Ok(Value::OutputList(vec![message])),
        Some(2) => Ok(Value::OutputList(vec![message, errnum])),
        Some(_) => Err(seek_error(
            FERROR_NAME,
            &FERROR_ERROR,
            "ferror: too many output arguments",
        )),
    }
}
