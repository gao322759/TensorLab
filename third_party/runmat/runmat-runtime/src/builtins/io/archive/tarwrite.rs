//! MATLAB-compatible `tar` / `untar` builtins.
//!
//! `tar(tarfilename, files)` stores the listed files (folders are expanded
//! recursively) using the `tar` crate's GNU headers. Absolute inputs are stored
//! under their basename and relative inputs keep their relative path, matching
//! MATLAB R2026a behaviour. `untar` extracts into the requested folder (current
//! folder when omitted) and returns the extracted names as a cell array.
//!
//! Documented gaps: gzip-compressed tar streams, gnutar/system-tar options and
//! the optional `verbose` argument.

use std::io::{Read, Write};
use std::path::{Component, Path, PathBuf};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, Value};

use super::zipwrite::{collect_entry, list_names, scalar_text};
use crate::{build_runtime_error, gather_if_needed_async, BuiltinResult, RuntimeError};

const ARCHIVE_FILES_OUT: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "filenames",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Cell array of archived or extracted entry names.",
}];
const TAR_INPUTS: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "tarfilename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Destination TAR archive path.",
    },
    BuiltinParamDescriptor {
        name: "files",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "File or folder name, or a cell array of names.",
    },
];
const TAR_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "tar(tarfilename, files)",
    inputs: &TAR_INPUTS,
    outputs: &ARCHIVE_FILES_OUT,
}];
const UNTAR_INPUT_ARCHIVE: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "tarfilename",
    ty: BuiltinParamType::StringScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "TAR archive path.",
}];
const UNTAR_INPUT_ARCHIVE_OUTPUT: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "tarfilename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "TAR archive path.",
    },
    BuiltinParamDescriptor {
        name: "outputfolder",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Destination folder for extracted files.",
    },
];
const UNTAR_SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "untar(tarfilename)",
        inputs: &UNTAR_INPUT_ARCHIVE,
        outputs: &ARCHIVE_FILES_OUT,
    },
    BuiltinSignatureDescriptor {
        label: "untar(tarfilename, outputfolder)",
        inputs: &UNTAR_INPUT_ARCHIVE_OUTPUT,
        outputs: &ARCHIVE_FILES_OUT,
    },
];

const TAR_ERROR_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.TAR.ARGUMENT",
    identifier: Some("RunMat:tar:InvalidArgument"),
    when: "The archive name, input list, or an input path is malformed or missing.",
    message: "tar: invalid argument",
};
const TAR_ERROR_IO: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.TAR.IO",
    identifier: Some("RunMat:tar:Io"),
    when: "The TAR archive or one of its entries cannot be written.",
    message: "tar: file I/O failed",
};
const TAR_ERRORS: [BuiltinErrorDescriptor; 2] = [TAR_ERROR_ARGUMENT, TAR_ERROR_IO];

const UNTAR_ERROR_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.UNTAR.ARGUMENT",
    identifier: Some("RunMat:untar:InvalidArgument"),
    when: "Arguments do not match supported untar invocation forms.",
    message: "untar: invalid argument",
};
const UNTAR_ERROR_FILE: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.UNTAR.FILE",
    identifier: Some("RunMat:untar:Filename"),
    when: "The TAR archive does not exist or is not readable.",
    message: "untar: archive not found",
};
const UNTAR_ERROR_IO: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.UNTAR.IO",
    identifier: Some("RunMat:untar:Io"),
    when: "Extraction fails due to filesystem I/O or an unsafe entry path.",
    message: "untar: extraction failed",
};
const UNTAR_ERRORS: [BuiltinErrorDescriptor; 3] =
    [UNTAR_ERROR_ARGUMENT, UNTAR_ERROR_FILE, UNTAR_ERROR_IO];

pub const TAR_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &TAR_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &TAR_ERRORS,
};
pub const UNTAR_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &UNTAR_SIGNATURES,
    output_mode: BuiltinOutputMode::Fixed,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &UNTAR_ERRORS,
};

fn tar_error(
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

fn map_control_flow(err: RuntimeError, builtin: &'static str) -> RuntimeError {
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

async fn gather_args(args: &[Value], builtin: &'static str) -> BuiltinResult<Vec<Value>> {
    let mut gathered = Vec::with_capacity(args.len());
    for value in args {
        gathered.push(
            gather_if_needed_async(value)
                .await
                .map_err(|err| map_control_flow(err, builtin))?,
        );
    }
    Ok(gathered)
}

fn resolve_archive(raw: &str, builtin: &'static str) -> BuiltinResult<PathBuf> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(tar_error(
            builtin,
            &TAR_ERROR_ARGUMENT,
            "tar: archive name must not be empty",
        ));
    }
    let expanded = crate::builtins::common::fs::expand_user_path(trimmed, builtin)
        .map_err(|detail| tar_error(builtin, &TAR_ERROR_ARGUMENT, detail))?;
    Ok(PathBuf::from(expanded))
}

fn names_cell(names: Vec<String>, builtin: &'static str) -> BuiltinResult<Value> {
    let count = names.len();
    let values = names
        .into_iter()
        .map(|name| Value::CharArray(CharArray::new_row(&name)))
        .collect();
    let cell = crate::make_cell(values, 1, count)
        .map_err(|detail| tar_error(builtin, &TAR_ERROR_IO, detail))?;
    Ok(Value::OutputList(vec![cell]))
}

#[runtime_builtin(
    name = "tar",
    category = "io/archive",
    summary = "Create a TAR archive from files or folders.",
    keywords = "tar,archive,compress,files,folder,io",
    accel = "cpu",
    suppress_auto_output = true,
    type_resolver(crate::builtins::io::archive::tarwrite::tar_type_resolver),
    descriptor(crate::builtins::io::archive::tarwrite::TAR_DESCRIPTOR),
    builtin_path = "crate::builtins::io::archive::tarwrite"
)]
async fn tar_builtin(tarfilename: Value, files: Value) -> BuiltinResult<Value> {
    let args = gather_args(&[tarfilename, files], "tar").await?;
    let tar_name = scalar_text(&args[0]).ok_or_else(|| {
        tar_error(
            "tar",
            &TAR_ERROR_ARGUMENT,
            "tar: archive name must be a character vector",
        )
    })?;
    let names = list_names(&args[1]).ok_or_else(|| {
        tar_error(
            "tar",
            &TAR_ERROR_ARGUMENT,
            "tar: files must be a character vector or cell array of names",
        )
    })?;
    if names.is_empty() {
        return Err(tar_error("tar", &TAR_ERROR_ARGUMENT, "tar: no input files given"));
    }
    let tar_path = resolve_archive(&tar_name, "tar")?;
    let mut entries = Vec::new();
    for name in &names {
        let raw = name.trim();
        if raw.is_empty() {
            return Err(tar_error(
                "tar",
                &TAR_ERROR_ARGUMENT,
                "tar: input name must not be empty",
            ));
        }
        let expanded = crate::builtins::common::fs::expand_user_path(raw, "tar")
            .map_err(|detail| tar_error("tar", &TAR_ERROR_ARGUMENT, detail))?;
        let path = PathBuf::from(&expanded);
        if !path.exists() {
            return Err(tar_error(
                "tar",
                &TAR_ERROR_ARGUMENT,
                format!("tar: file \"{raw}\" does not exist"),
            ));
        }
        let absolute = Path::new(raw).is_absolute() || expanded != raw;
        collect_entry(&path, raw, absolute, &mut entries);
    }
    if entries.is_empty() {
        return Err(tar_error("tar", &TAR_ERROR_ARGUMENT, "tar: no files matched"));
    }

    let file = std::fs::File::create(&tar_path).map_err(|err| {
        tar_error(
            "tar",
            &TAR_ERROR_IO,
            format!("tar: unable to create \"{}\" ({err})", tar_path.display()),
        )
    })?;
    let mut builder = tar::Builder::new(file);
    let mut archived = Vec::with_capacity(entries.len());
    for entry in &entries {
        let data = std::fs::read(&entry.path).map_err(|err| {
            tar_error(
                "tar",
                &TAR_ERROR_IO,
                format!("tar: unable to read \"{}\" ({err})", entry.path.display()),
            )
        })?;
        let mut header = tar::Header::new_gnu();
        header.set_size(data.len() as u64);
        header.set_mode(0o644);
        header.set_mtime(0);
        header.set_entry_type(tar::EntryType::Regular);
        let mut slice = data.as_slice();
        builder
            .append_data(&mut header, &entry.name, &mut slice)
            .map_err(|err| tar_error("tar", &TAR_ERROR_IO, format!("tar: cannot add entry ({err})")))?;
        archived.push(entry.name.clone());
    }
    builder
        .finish()
        .map_err(|err| tar_error("tar", &TAR_ERROR_IO, format!("tar: cannot finalize archive ({err})")))?;

    names_cell(archived, "tar")
}

#[runtime_builtin(
    name = "untar",
    category = "io/archive",
    summary = "Extract files from TAR archives.",
    keywords = "untar,tar,archive,extract,io",
    accel = "cpu",
    suppress_auto_output = true,
    type_resolver(crate::builtins::io::archive::tarwrite::untar_type_resolver),
    descriptor(crate::builtins::io::archive::tarwrite::UNTAR_DESCRIPTOR),
    builtin_path = "crate::builtins::io::archive::tarwrite"
)]
async fn untar_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    let gathered = gather_args(&args, "untar").await?;
    let archive_name = match gathered.as_slice() {
        [archive] => scalar_text(archive),
        [archive, folder] => {
            if scalar_text(folder).is_none() {
                return Err(tar_error(
                    "untar",
                    &UNTAR_ERROR_ARGUMENT,
                    "untar: output folder must be a character vector",
                ));
            }
            scalar_text(archive)
        }
        _ => None,
    };
    let archive_name = archive_name.ok_or_else(|| {
        tar_error(
            "untar",
            &UNTAR_ERROR_ARGUMENT,
            "untar: archive name must be a character vector",
        )
    })?;
    let folder_text = match gathered.as_slice() {
        [_, folder] => scalar_text(folder),
        _ => None,
    };

    let archive_path = resolve_archive(&archive_name, "untar")?;
    if !archive_path.exists() {
        return Err(tar_error(
            "untar",
            &UNTAR_ERROR_FILE,
            format!("untar: file \"{archive_name}\" does not exist"),
        ));
    }
    let output_root = match folder_text.as_deref() {
        Some(raw) => {
            let expanded = crate::builtins::common::fs::expand_user_path(raw.trim(), "untar")
                .map_err(|detail| tar_error("untar", &UNTAR_ERROR_ARGUMENT, detail))?;
            let path = PathBuf::from(expanded);
            if path.is_absolute() {
                path
            } else {
                std::env::current_dir()
                    .map_err(|err| {
                        tar_error(
                            "untar",
                            &UNTAR_ERROR_IO,
                            format!("untar: unable to resolve current folder ({err})"),
                        )
                    })?
                    .join(path)
            }
        }
        None => std::env::current_dir().map_err(|err| {
            tar_error(
                "untar",
                &UNTAR_ERROR_IO,
                format!("untar: unable to resolve current folder ({err})"),
            )
        })?,
    };
    std::fs::create_dir_all(&output_root).map_err(|err| {
        tar_error(
            "untar",
            &UNTAR_ERROR_IO,
            format!(
                "untar: unable to create output folder \"{}\" ({err})",
                output_root.display()
            ),
        )
    })?;

    let file = std::fs::File::open(&archive_path).map_err(|err| {
        tar_error(
            "untar",
            &UNTAR_ERROR_FILE,
            format!("untar: unable to open \"{}\" ({err})", archive_path.display()),
        )
    })?;
    let mut archive = tar::Archive::new(file);
    archive.set_preserve_mtime(false);
    archive.set_preserve_permissions(false);
    let entries = archive
        .entries()
        .map_err(|err| tar_error("untar", &UNTAR_ERROR_IO, format!("untar: cannot read archive ({err})")))?;

    let mut extracted = Vec::new();
    for entry in entries {
        let mut entry = entry
            .map_err(|err| tar_error("untar", &UNTAR_ERROR_IO, format!("untar: bad entry ({err})")))?;
        let entry_path = entry
            .path()
            .map_err(|err| tar_error("untar", &UNTAR_ERROR_IO, format!("untar: bad entry name ({err})")))?
            .to_path_buf();
        if entry_path.is_absolute()
            || entry_path
                .components()
                .any(|component| matches!(component, Component::ParentDir))
        {
            return Err(tar_error(
                "untar",
                &UNTAR_ERROR_IO,
                "untar: unsafe archive path",
            ));
        }
        let dest = output_root.join(&entry_path);
        if entry.header().entry_type().is_dir() {
            std::fs::create_dir_all(&dest).map_err(|err| {
                tar_error(
                    "untar",
                    &UNTAR_ERROR_IO,
                    format!("untar: unable to create \"{}\" ({err})", dest.display()),
                )
            })?;
            continue;
        }
        if let Some(parent) = dest.parent() {
            std::fs::create_dir_all(parent).map_err(|err| {
                tar_error(
                    "untar",
                    &UNTAR_ERROR_IO,
                    format!("untar: unable to create \"{}\" ({err})", parent.display()),
                )
            })?;
        }
        let mut out = std::fs::File::create(&dest).map_err(|err| {
            tar_error(
                "untar",
                &UNTAR_ERROR_IO,
                format!("untar: unable to write \"{}\" ({err})", dest.display()),
            )
        })?;
        let mut buffer = Vec::new();
        entry.read_to_end(&mut buffer).map_err(|err| {
            tar_error(
                "untar",
                &UNTAR_ERROR_IO,
                format!("untar: unable to read entry data ({err})"),
            )
        })?;
        out.write_all(&buffer).map_err(|err| {
            tar_error(
                "untar",
                &UNTAR_ERROR_IO,
                format!("untar: unable to write \"{}\" ({err})", dest.display()),
            )
        })?;
        if folder_text.is_some() {
            extracted.push(dest.to_string_lossy().into_owned());
        } else {
            extracted.push(entry_path.to_string_lossy().replace('\\', "/"));
        }
    }

    names_cell(extracted, "untar")
}

pub(crate) fn tar_type_resolver(
    _args: &[runmat_builtins::Type],
    _ctx: &runmat_builtins::ResolveContext,
) -> runmat_builtins::Type {
    runmat_builtins::Type::Unknown
}

pub(crate) fn untar_type_resolver(
    _args: &[runmat_builtins::Type],
    _ctx: &runmat_builtins::ResolveContext,
) -> runmat_builtins::Type {
    runmat_builtins::Type::Unknown
}
