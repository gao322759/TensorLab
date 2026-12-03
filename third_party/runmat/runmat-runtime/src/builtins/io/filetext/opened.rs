//! MATLAB-compatible `openedFiles` builtin.
//!
//! Returns the identifiers of every file currently opened with `fopen`, in
//! ascending order. Standard streams (`stdin`/`stdout`/`stderr`) are not
//! reported, matching MATLAB R2026a, which returns a 0x0 double when no user
//! file is open.

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{Tensor, Value};

use crate::builtins::io::filetext::registry;
use crate::{build_runtime_error, BuiltinResult};

const BUILTIN_NAME: &str = "openedFiles";

const OUT_FIDS: [runmat_builtins::BuiltinParamDescriptor; 1] =
    [runmat_builtins::BuiltinParamDescriptor {
        name: "fids",
        ty: runmat_builtins::BuiltinParamType::Any,
        arity: runmat_builtins::BuiltinParamArity::Required,
        default: None,
        description: "Identifiers of open files (1-by-n double row vector).",
    }];

const OPENED_FILES_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "fids = openedFiles",
    inputs: &[],
    outputs: &OUT_FIDS,
}];

const OPENED_FILES_ERROR: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.OPENEDFILES.ERROR",
    identifier: Some("RunMat:openedFiles:InvalidCall"),
    when: "The builtin is called with arguments or its result cannot be materialized.",
    message: "openedFiles: invalid call",
};
const OPENED_FILES_ERRORS: [BuiltinErrorDescriptor; 1] = [OPENED_FILES_ERROR];

pub const OPENED_FILES_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &OPENED_FILES_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &OPENED_FILES_ERRORS,
};

fn opened_files_error(message: impl Into<String>) -> crate::RuntimeError {
    build_runtime_error(message)
        .with_builtin(BUILTIN_NAME)
        .with_identifier("RunMat:openedFiles:InvalidCall")
        .build()
}

pub(crate) fn opened_files_type_resolver(
    _args: &[runmat_builtins::Type],
    _ctx: &runmat_builtins::ResolveContext,
) -> runmat_builtins::Type {
    runmat_builtins::Type::Unknown
}

#[runtime_builtin(
    name = "openedFiles",
    category = "io/filetext",
    summary = "Identifiers of currently open files.",
    keywords = "openedFiles,fopen,files,io,file identifier",
    accel = "cpu",
    suppress_auto_output = true,
    type_resolver(crate::builtins::io::filetext::opened::opened_files_type_resolver),
    descriptor(crate::builtins::io::filetext::opened::OPENED_FILES_DESCRIPTOR),
    builtin_path = "crate::builtins::io::filetext::opened"
)]
async fn opened_files_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    if !args.is_empty() {
        return Err(opened_files_error(
            "openedFiles: too many input arguments",
        ));
    }
    let ids: Vec<f64> = registry::list_infos()
        .into_iter()
        .filter(|info| info.path.is_some())
        .map(|info| info.id as f64)
        .collect();
    if ids.is_empty() {
        return Ok(Value::Tensor(
            Tensor::new(Vec::new(), vec![0, 0])
                .map_err(|detail| opened_files_error(detail))?,
        ));
    }
    let count = ids.len();
    Ok(Value::Tensor(
        Tensor::new(ids, vec![1, count]).map_err(|detail| opened_files_error(detail))?,
    ))
}
