//! MATLAB-compatible `zip` builtin (create ZIP archives).
//!
//! Uses the same `zip` crate as `unzip`. Entries store paths relative to the
//! input parent (basename for absolute inputs), matching MATLAB's behavior of
//! extracting next to the requested output folder. Documented gaps: password
//! protection, ZIP64-only inputs, and the optional root-folder argument.

use std::io::Write;
use std::path::{Path, PathBuf};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, Value};

use crate::{build_runtime_error, gather_if_needed_async, BuiltinResult, RuntimeError};

const BUILTIN_NAME: &str = "zip";

const OUT_FILES: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "filenames",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Cell array of archived entry names.",
}];
const IN_ZIP_FILES: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "zipfilename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Destination ZIP archive path.",
    },
    BuiltinParamDescriptor {
        name: "files",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "File or folder name, or a cell array of names.",
    },
];

const ZIP_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "zip(zipfilename, files)",
    inputs: &IN_ZIP_FILES,
    outputs: &OUT_FILES,
}];

const ERROR_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ZIP.ARGUMENT",
    identifier: Some("RunMat:zip:InvalidArgument"),
    when: "The archive name, input list, or an input path is malformed or missing.",
    message: "zip: invalid argument",
};
const ERROR_IO: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.ZIP.IO",
    identifier: Some("RunMat:zip:Io"),
    when: "The ZIP archive or one of its entries cannot be written.",
    message: "zip: file I/O failed",
};
const ERRORS: [BuiltinErrorDescriptor; 2] = [ERROR_ARGUMENT, ERROR_IO];

pub const ZIP_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &ZIP_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &ERRORS,
};

fn zip_error(
    error: &'static BuiltinErrorDescriptor,
    message: impl Into<String>,
) -> RuntimeError {
    let mut builder = build_runtime_error(message).with_builtin(BUILTIN_NAME);
    if let Some(identifier) = error.identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

fn map_control_flow(err: RuntimeError) -> RuntimeError {
    let identifier = err.identifier().map(|value| value.to_string());
    let message = err.message().to_string();
    let mut builder = build_runtime_error(message)
        .with_builtin(BUILTIN_NAME)
        .with_source(err);
    if let Some(identifier) = identifier {
        builder = builder.with_identifier(identifier);
    }
    builder.build()
}

pub(crate) fn scalar_text(value: &Value) -> Option<String> {
    match value {
        Value::String(s) => Some(s.clone()),
        Value::CharArray(ca) if ca.rows == 1 => Some(ca.data.iter().collect()),
        Value::StringArray(sa) if sa.data.len() == 1 => Some(sa.data[0].clone()),
        _ => None,
    }
}

pub(crate) fn list_names(value: &Value) -> Option<Vec<String>> {
    if let Some(text) = scalar_text(value) {
        return Some(vec![text]);
    }
    match value {
        Value::StringArray(sa) => Some(sa.data.clone()),
        Value::Cell(cell) => {
            let mut names = Vec::with_capacity(cell.data.len());
            for item in &cell.data {
                names.push(scalar_text(item)?);
            }
            Some(names)
        }
        _ => None,
    }
}

pub(crate) struct ArchiveEntry {
    pub(crate) name: String,
    pub(crate) path: PathBuf,
}

pub(crate) fn collect_entry(
    path: &Path,
    display: &str,
    absolute_input: bool,
    out: &mut Vec<ArchiveEntry>,
) {
    if path.is_dir() {
        let base = path.parent().unwrap_or(path);
        collect_dir(path, base, out);
        return;
    }
    let name = if absolute_input {
        path.file_name()
            .map(|value| value.to_string_lossy().into_owned())
            .unwrap_or_else(|| display.replace('\\', "/"))
    } else {
        display.replace('\\', "/")
    };
    out.push(ArchiveEntry {
        name,
        path: path.to_path_buf(),
    });
}

fn collect_dir(dir: &Path, base: &Path, out: &mut Vec<ArchiveEntry>) {
    let Ok(entries) = std::fs::read_dir(dir) else {
        return;
    };
    let mut entries: Vec<_> = entries.filter_map(|entry| entry.ok()).collect();
    entries.sort_by_key(|entry| entry.path());
    for entry in entries {
        let path = entry.path();
        if path.is_dir() {
            collect_dir(&path, base, out);
        } else {
            let name = path
                .strip_prefix(base)
                .map(|value| value.to_string_lossy().replace('\\', "/"))
                .unwrap_or_else(|_| {
                    path.file_name()
                        .map(|value| value.to_string_lossy().into_owned())
                        .unwrap_or_default()
                });
            out.push(ArchiveEntry { name, path });
        }
    }
}

#[runtime_builtin(
    name = "zip",
    category = "io/archive",
    summary = "Create a ZIP archive from files or folders.",
    keywords = "zip,archive,compress,files,folder,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::archive::zipwrite::zip_type_resolver),
    descriptor(crate::builtins::io::archive::zipwrite::ZIP_DESCRIPTOR),
    builtin_path = "crate::builtins::io::archive::zipwrite"
)]
async fn zip_builtin(zipfilename: Value, files: Value) -> BuiltinResult<Value> {
    let zip_value = gather_if_needed_async(&zipfilename)
        .await
        .map_err(map_control_flow)?;
    let files_value = gather_if_needed_async(&files)
        .await
        .map_err(map_control_flow)?;
    let zip_name = scalar_text(&zip_value).ok_or_else(|| {
        zip_error(&ERROR_ARGUMENT, "zip: archive name must be a character vector")
    })?;
    let names = list_names(&files_value).ok_or_else(|| {
        zip_error(
            &ERROR_ARGUMENT,
            "zip: files must be a character vector or cell array of names",
        )
    })?;
    if names.is_empty() {
        return Err(zip_error(&ERROR_ARGUMENT, "zip: no input files given"));
    }
    let zip_path = resolve(&zip_name)?;
    let mut entries = Vec::new();
    for name in &names {
        let raw = name.trim();
        if raw.is_empty() {
            return Err(zip_error(&ERROR_ARGUMENT, "zip: input name must not be empty"));
        }
        let expanded = crate::builtins::common::fs::expand_user_path(raw, BUILTIN_NAME)
            .map_err(|detail| zip_error(&ERROR_ARGUMENT, detail))?;
        let path = Path::new(&expanded).to_path_buf();
        if !path.exists() {
            return Err(zip_error(
                &ERROR_ARGUMENT,
                format!("zip: file \"{raw}\" does not exist"),
            ));
        }
        let absolute = Path::new(raw).is_absolute() || expanded != raw;
        collect_entry(&path, raw, absolute, &mut entries);
    }
    if entries.is_empty() {
        return Err(zip_error(&ERROR_ARGUMENT, "zip: no files matched"));
    }

    let file = std::fs::File::create(&zip_path).map_err(|err| {
        zip_error(
            &ERROR_IO,
            format!("zip: unable to create \"{}\" ({err})", zip_path.display()),
        )
    })?;
    let mut writer = zip::ZipWriter::new(file);
    let options = zip::write::SimpleFileOptions::default()
        .compression_method(zip::CompressionMethod::Deflated);
    let mut archived = Vec::with_capacity(entries.len());
    for entry in &entries {
        let data = std::fs::read(&entry.path).map_err(|err| {
            zip_error(
                &ERROR_IO,
                format!("zip: unable to read \"{}\" ({err})", entry.path.display()),
            )
        })?;
        writer
            .start_file(entry.name.clone(), options)
            .map_err(|err| zip_error(&ERROR_IO, format!("zip: cannot add entry ({err})")))?;
        writer
            .write_all(&data)
            .map_err(|err| zip_error(&ERROR_IO, format!("zip: cannot write entry ({err})")))?;
        archived.push(entry.name.clone());
    }
    writer
        .finish()
        .map_err(|err| zip_error(&ERROR_IO, format!("zip: cannot finalize archive ({err})")))?;

    let values: Vec<Value> = archived
        .into_iter()
        .map(|name| Value::CharArray(CharArray::new_row(&name)))
        .collect();
    let cell = crate::make_cell(values, names.len(), 1)
        .map_err(|detail| zip_error(&ERROR_IO, detail))?;
    Ok(Value::OutputList(vec![cell]))
}

fn resolve(raw: &str) -> BuiltinResult<PathBuf> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(zip_error(&ERROR_ARGUMENT, "zip: archive name must not be empty"));
    }
    let expanded = crate::builtins::common::fs::expand_user_path(trimmed, BUILTIN_NAME)
        .map_err(|detail| zip_error(&ERROR_ARGUMENT, detail))?;
    Ok(Path::new(&expanded).to_path_buf())
}

pub(crate) fn zip_type_resolver(
    _args: &[runmat_builtins::Type],
    _ctx: &runmat_builtins::ResolveContext,
) -> runmat_builtins::Type {
    runmat_builtins::Type::Unknown
}
