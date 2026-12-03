//! Host/system compatibility builtins: `matlabProcessID`, `isSymbolicLink`,
//! `beep` and `home`.

use std::sync::atomic::{AtomicBool, Ordering};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinOutputMode, BuiltinParamArity,
    BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, IntValue, LogicalArray, Tensor, Value};

use crate::builtins::io::repl_fs::compat::{compat_error, gather_args, value_to_path};
use crate::{build_runtime_error, BuiltinResult};
use runmat_filesystem as vfs;

const INPUTS_NONE: [BuiltinParamDescriptor; 0] = [];
const INPUTS_ONE: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "input",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Input argument.",
}];
const OUTPUT_VALUE: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "value",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Result value.",
}];

const MATLABPROCESSID_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "id = matlabProcessID()",
    inputs: &INPUTS_NONE,
    outputs: &OUTPUT_VALUE,
}];
pub const MATLABPROCESSID_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &MATLABPROCESSID_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &[],
};

const ISSYMBOLICLINK_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "tf = isSymbolicLink(path)",
    inputs: &INPUTS_ONE,
    outputs: &OUTPUT_VALUE,
}];
pub const ISSYMBOLICLINK_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &ISSYMBOLICLINK_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &[],
};

const BEEP_SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "state = beep()",
        inputs: &INPUTS_NONE,
        outputs: &OUTPUT_VALUE,
    },
    BuiltinSignatureDescriptor {
        label: "state = beep(option)",
        inputs: &INPUTS_ONE,
        outputs: &OUTPUT_VALUE,
    },
];
pub const BEEP_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &BEEP_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &[],
};

const HOME_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "home()",
    inputs: &INPUTS_NONE,
    outputs: &OUTPUT_VALUE,
}];
pub const HOME_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &HOME_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &[],
};

fn host_error(name: &str, identifier: Option<&str>, message: &str) -> crate::RuntimeError {
    let mut builder = build_runtime_error(message).with_builtin(name);
    if let Some(identifier) = identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

fn text_error(name: &str) -> crate::RuntimeError {
    host_error(
        name,
        Some("MATLAB:string:MustBeCharCellArrayOrString"),
        "Input path must be text.",
    )
}

fn logical_array(values: Vec<bool>, shape: Vec<usize>, name: &str) -> BuiltinResult<Value> {
    Ok(Value::LogicalArray(
        LogicalArray::new(values.into_iter().map(u8::from).collect(), shape)
            .map_err(|err| compat_error(name, err))?,
    ))
}

async fn is_symbolic_link(path: &std::path::Path) -> bool {
    vfs::symlink_metadata_async(path)
        .await
        .is_ok_and(|meta| meta.is_symlink())
}

#[runtime_builtin(
    name = "matlabProcessID",
    category = "io/repl_fs",
    summary = "Return the operating-system process identifier of the current process.",
    keywords = "matlabProcessID,pid,process,id",
    accel = "cpu",
    type_resolver(crate::builtins::io::type_resolvers::num_type),
    descriptor(crate::builtins::io::repl_fs::host::MATLABPROCESSID_DESCRIPTOR),
    builtin_path = "crate::builtins::io::repl_fs::host"
)]
async fn matlab_process_id_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    if !args.is_empty() {
        return Err(host_error(
            "matlabProcessID",
            Some("MATLAB:maxrhs"),
            "Too many input arguments.",
        ));
    }
    Ok(Value::Int(IntValue::U64(u64::from(std::process::id()))))
}

#[runtime_builtin(
    name = "isSymbolicLink",
    category = "io/repl_fs",
    summary = "Return true for paths that name symbolic links.",
    keywords = "isSymbolicLink,symlink,link,predicate",
    accel = "cpu",
    type_resolver(crate::builtins::io::type_resolvers::bool_type),
    descriptor(crate::builtins::io::repl_fs::host::ISSYMBOLICLINK_DESCRIPTOR),
    builtin_path = "crate::builtins::io::repl_fs::host"
)]
async fn is_symbolic_link_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    let args = gather_args("isSymbolicLink", &args).await?;
    if args.len() != 1 {
        return Err(host_error(
            "isSymbolicLink",
            None,
            "isSymbolicLink: expected exactly one input argument",
        ));
    }
    match &args[0] {
        Value::StringArray(array) => {
            let mut values = Vec::with_capacity(array.data.len());
            for text in &array.data {
                let path = value_to_path(&Value::String(text.clone()), "isSymbolicLink", "path")?;
                values.push(is_symbolic_link(&path).await);
            }
            logical_array(values, array.shape.clone(), "isSymbolicLink")
        }
        Value::Cell(array) => {
            let mut values = Vec::with_capacity(array.data.len());
            for value in &array.data {
                let path = value_to_path(value, "isSymbolicLink", "path")
                    .map_err(|_| text_error("isSymbolicLink"))?;
                values.push(is_symbolic_link(&path).await);
            }
            logical_array(values, array.shape.clone(), "isSymbolicLink")
        }
        value => {
            let path = value_to_path(value, "isSymbolicLink", "path")
                .map_err(|_| text_error("isSymbolicLink"))?;
            Ok(Value::Bool(is_symbolic_link(&path).await))
        }
    }
}

static BEEP_ENABLED: AtomicBool = AtomicBool::new(true);

#[runtime_builtin(
    name = "beep",
    category = "io/repl_fs",
    summary = "Play the system beep and query or set the beep state.",
    keywords = "beep,sound,alert,on,off",
    accel = "cpu",
    type_resolver(crate::builtins::io::type_resolvers::string_type),
    descriptor(crate::builtins::io::repl_fs::host::BEEP_DESCRIPTOR),
    builtin_path = "crate::builtins::io::repl_fs::host"
)]
async fn beep_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    if args.len() > 1 {
        return Err(host_error(
            "beep",
            Some("MATLAB:maxrhs"),
            "Too many input arguments.",
        ));
    }
    if args.len() == 1 {
        let args = gather_args("beep", &args).await?;
        let text = match &args[0] {
            Value::String(text) => text.clone(),
            Value::CharArray(array) if array.rows == 1 => array.data.iter().collect(),
            Value::StringArray(array) if array.data.len() == 1 => array.data[0].clone(),
            _ => {
                return Err(host_error(
                    "beep",
                    Some("MATLAB:badopt"),
                    "Unknown command option.",
                ))
            }
        };
        match text.to_ascii_lowercase().as_str() {
            "on" => BEEP_ENABLED.store(true, Ordering::Relaxed),
            "off" => BEEP_ENABLED.store(false, Ordering::Relaxed),
            _ => {
                return Err(host_error(
                    "beep",
                    Some("MATLAB:badopt"),
                    "Unknown command option.",
                ))
            }
        }
    }
    let mode = if BEEP_ENABLED.load(Ordering::Relaxed) {
        "on"
    } else {
        "off"
    };
    Ok(Value::CharArray(CharArray::new_row(mode)))
}

#[runtime_builtin(
    name = "home",
    category = "io/repl_fs",
    summary = "Scroll the command window to the top (no-op for headless hosts).",
    keywords = "home,console,scroll,clear",
    sink = true,
    suppress_auto_output = true,
    descriptor(crate::builtins::io::repl_fs::host::HOME_DESCRIPTOR),
    builtin_path = "crate::builtins::io::repl_fs::host"
)]
async fn home_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    if !args.is_empty() {
        return Err(host_error(
            "home",
            Some("MATLAB:maxrhs"),
            "Too many input arguments.",
        ));
    }
    // Deliberately a no-op: emitting a clear-screen event would erase console
    // output that hosts have already captured/replayed (MATLAB `home` only
    // scrolls the interactive window).
    Ok(Value::Tensor(Tensor::zeros(vec![0, 0])))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn descriptors_expose_core_signatures() {
        let beep_labels: Vec<&str> = BEEP_DESCRIPTOR
            .signatures
            .iter()
            .map(|sig| sig.label)
            .collect();
        assert!(beep_labels.contains(&"state = beep()"));
        assert!(beep_labels.contains(&"state = beep(option)"));
        assert_eq!(HOME_DESCRIPTOR.signatures[0].label, "home()");
        assert_eq!(
            MATLABPROCESSID_DESCRIPTOR.signatures[0].label,
            "id = matlabProcessID()"
        );
        assert_eq!(
            ISSYMBOLICLINK_DESCRIPTOR.signatures[0].label,
            "tf = isSymbolicLink(path)"
        );
    }
}
