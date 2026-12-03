//! MATLAB-compatible NetCDF file I/O builtins.
//!
//! The classic NetCDF formats (CDF-1 and the 64-bit offset CDF-2) are read and
//! written by a pure-Rust implementation of the on-disk header/data layout.
//! NetCDF-4 files (the HDF5 container format) are read through the native HDF5
//! library.  Documented gaps: NetCDF-4/64-bit-data writing, record (unlimited)
//! dimensions on the write path, compression, and string variables.

use std::fs;
use std::path::{Path, PathBuf};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor, Type,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, StructValue, Tensor, Value};

use crate::builtins::common::fs::expand_user_path;
use crate::{build_runtime_error, gather_if_needed_async, BuiltinResult, RuntimeError};

const NCRED_NAME: &str = "ncread";
const NCINFO_NAME: &str = "ncinfo";
const NCDISP_NAME: &str = "ncdisp";
const NCCREATE_NAME: &str = "nccreate";
const NCWRITE_NAME: &str = "ncwrite";
const NCREDATT_NAME: &str = "ncreadatt";
const NCWRITEATT_NAME: &str = "ncwriteatt";
const NCWRITESCHEMA_NAME: &str = "ncwriteschema";

// ---------------------------------------------------------------- descriptors

const OUT_DATA: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "data",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Variable or attribute contents.",
}];
const OUT_INFO: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "info",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "NetCDF metadata structure.",
}];
const OUT_TEXT: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "text",
    ty: BuiltinParamType::StringScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Textual NetCDF metadata display.",
}];
const OUT_NONE: [BuiltinParamDescriptor; 0] = [];

const IN_FILE_VAR: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "varname",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Variable name.",
    },
];
const IN_FILE_VAR_SELECTION: [BuiltinParamDescriptor; 5] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "varname",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Variable name.",
    },
    BuiltinParamDescriptor {
        name: "start",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "One-based starting subscript for each dimension.",
    },
    BuiltinParamDescriptor {
        name: "count",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Number of elements to read in each dimension.",
    },
    BuiltinParamDescriptor {
        name: "stride",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Stride for each dimension.",
    },
];
const IN_FILE_VAR_VALUE: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "varname",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Variable name.",
    },
    BuiltinParamDescriptor {
        name: "data",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Data to write.",
    },
];
const IN_FILE_VAR_VALUE_START: [BuiltinParamDescriptor; 4] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "varname",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Variable name.",
    },
    BuiltinParamDescriptor {
        name: "data",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Data to write.",
    },
    BuiltinParamDescriptor {
        name: "start",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "One-based starting subscript for each dimension.",
    },
];
const IN_FILE_ONLY: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "filename",
    ty: BuiltinParamType::StringScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "NetCDF file name.",
}];
const IN_FILE_OPTIONAL_VAR: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "varname",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Variable name (omit for the whole file).",
    },
];
const IN_FILE_LOCATION_ATTRIBUTE: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "location",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Variable name or '/' for global attributes.",
    },
    BuiltinParamDescriptor {
        name: "attribute",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Attribute name.",
    },
];
const IN_FILE_LOCATION_ATTRIBUTE_VALUE: [BuiltinParamDescriptor; 4] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "location",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Variable name or '/' for global attributes.",
    },
    BuiltinParamDescriptor {
        name: "attribute",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Attribute name.",
    },
    BuiltinParamDescriptor {
        name: "value",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Attribute value.",
    },
];
const IN_FILE_SCHEMA: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "schema",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Schema structure returned by ncinfo.",
    },
];
const IN_FILE_VAR_NAMEVALUE: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "NetCDF file name.",
    },
    BuiltinParamDescriptor {
        name: "varname",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Variable name.",
    },
    BuiltinParamDescriptor {
        name: "nameValue",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Variadic,
        default: None,
        description: "Name-value options such as 'Dimensions' and 'Datatype'.",
    },
];

const NCRED_SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "data = ncread(filename, varname)",
        inputs: &IN_FILE_VAR,
        outputs: &OUT_DATA,
    },
    BuiltinSignatureDescriptor {
        label: "data = ncread(filename, varname, start, count, stride)",
        inputs: &IN_FILE_VAR_SELECTION,
        outputs: &OUT_DATA,
    },
];
const NCINFO_SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "info = ncinfo(filename)",
        inputs: &IN_FILE_ONLY,
        outputs: &OUT_INFO,
    },
    BuiltinSignatureDescriptor {
        label: "info = ncinfo(filename, varname)",
        inputs: &IN_FILE_OPTIONAL_VAR,
        outputs: &OUT_INFO,
    },
];
const NCDISP_SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "text = ncdisp(filename)",
        inputs: &IN_FILE_ONLY,
        outputs: &OUT_TEXT,
    },
    BuiltinSignatureDescriptor {
        label: "text = ncdisp(filename, varname)",
        inputs: &IN_FILE_OPTIONAL_VAR,
        outputs: &OUT_TEXT,
    },
];
const NCCREATE_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "nccreate(filename, varname, 'Dimensions', dims, 'Datatype', type, 'Format', fmt)",
    inputs: &IN_FILE_VAR_NAMEVALUE,
    outputs: &OUT_NONE,
}];
const NCWRITE_SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "ncwrite(filename, varname, data)",
        inputs: &IN_FILE_VAR_VALUE,
        outputs: &OUT_NONE,
    },
    BuiltinSignatureDescriptor {
        label: "ncwrite(filename, varname, data, start)",
        inputs: &IN_FILE_VAR_VALUE_START,
        outputs: &OUT_NONE,
    },
];
const NCREDATT_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "value = ncreadatt(filename, location, attribute)",
    inputs: &IN_FILE_LOCATION_ATTRIBUTE,
    outputs: &OUT_DATA,
}];
const NCWRITEATT_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "ncwriteatt(filename, location, attribute, value)",
    inputs: &IN_FILE_LOCATION_ATTRIBUTE_VALUE,
    outputs: &OUT_NONE,
}];
const NCWRITESCHEMA_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "ncwriteschema(filename, schema)",
    inputs: &IN_FILE_SCHEMA,
    outputs: &OUT_NONE,
}];

const ERR_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.NETCDF.ARGUMENT",
    identifier: Some("RunMat:netcdf:InvalidArgument"),
    when: "A file name, variable name, selection vector, or option is malformed.",
    message: "netcdf: invalid argument",
};
const ERR_IO: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.NETCDF.IO",
    identifier: Some("RunMat:netcdf:Io"),
    when: "The NetCDF file cannot be opened, parsed, written, or truncated.",
    message: "netcdf: file I/O failed",
};
const ERR_UNSUPPORTED: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.NETCDF.UNSUPPORTED",
    identifier: Some("RunMat:netcdf:Unsupported"),
    when: "The requested format, datatype, or feature is outside the supported subset.",
    message: "netcdf: unsupported feature",
};
const ERRORS: [BuiltinErrorDescriptor; 3] = [ERR_ARGUMENT, ERR_IO, ERR_UNSUPPORTED];

macro_rules! descriptor {
    ($name:ident, $sigs:expr) => {
        pub const $name: BuiltinDescriptor = BuiltinDescriptor {
            signatures: &$sigs,
            output_mode: BuiltinOutputMode::Fixed,
            completion_policy: BuiltinCompletionPolicy::Public,
            errors: &ERRORS,
        };
    };
}

descriptor!(NCRED_DESCRIPTOR, NCRED_SIGNATURES);
descriptor!(NCINFO_DESCRIPTOR, NCINFO_SIGNATURES);
descriptor!(NCDISP_DESCRIPTOR, NCDISP_SIGNATURES);
descriptor!(NCCREATE_DESCRIPTOR, NCCREATE_SIGNATURES);
descriptor!(NCWRITE_DESCRIPTOR, NCWRITE_SIGNATURES);
descriptor!(NCREDATT_DESCRIPTOR, NCREDATT_SIGNATURES);
descriptor!(NCWRITEATT_DESCRIPTOR, NCWRITEATT_SIGNATURES);
descriptor!(NCWRITESCHEMA_DESCRIPTOR, NCWRITESCHEMA_SIGNATURES);

fn nc_type_resolver(_args: &[Type], _ctx: &runmat_builtins::ResolveContext) -> Type {
    Type::Unknown
}

// ---------------------------------------------------------------- shared helpers

fn nc_error(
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

async fn gather(value: &Value, builtin: &'static str) -> BuiltinResult<Value> {
    gather_if_needed_async(value)
        .await
        .map_err(|err| map_control_flow(builtin, err))
}

async fn gather_args(builtin: &'static str, args: &[Value]) -> BuiltinResult<Vec<Value>> {
    let mut out = Vec::with_capacity(args.len());
    for arg in args {
        out.push(gather(arg, builtin).await?);
    }
    Ok(out)
}

fn string_scalar(value: &Value, builtin: &'static str, label: &str) -> BuiltinResult<String> {
    match value {
        Value::String(s) => Ok(s.clone()),
        Value::CharArray(ca) if ca.rows == 1 => Ok(ca.data.iter().collect()),
        Value::StringArray(sa) if sa.data.len() == 1 => Ok(sa.data[0].clone()),
        _ => Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: expected {label} as a string scalar or character vector"),
        )),
    }
}

fn resolve_path(value: &Value, builtin: &'static str) -> BuiltinResult<PathBuf> {
    let raw = string_scalar(value, builtin, "filename")?;
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: filename must not be empty"),
        ));
    }
    let expanded = expand_user_path(trimmed, builtin)
        .map_err(|msg| nc_error(builtin, &ERR_ARGUMENT, msg))?;
    Ok(Path::new(&expanded).to_path_buf())
}

fn value_numbers(value: &Value) -> Option<Vec<f64>> {
    match value {
        Value::Num(n) => Some(vec![*n]),
        Value::Bool(b) => Some(vec![if *b { 1.0 } else { 0.0 }]),
        Value::Int(v) => Some(vec![v.to_f64()]),
        Value::Tensor(t) => Some(t.materialize_f64()),
        Value::LogicalArray(a) => Some(
            a.data
                .iter()
                .map(|&b| if b != 0 { 1.0 } else { 0.0 })
                .collect(),
        ),
        _ => None,
    }
}

fn tensor_value(data: Vec<f64>, shape: Vec<usize>, builtin: &'static str) -> BuiltinResult<Value> {
    // NetCDF 1-D variables surface as MATLAB column vectors (N-by-1).
    let shape = match shape.len() {
        0 => vec![1, 1],
        1 => vec![shape[0], 1],
        _ => shape,
    };
    if data.len() == 1 {
        return Ok(Value::Num(data[0]));
    }
    Tensor::new(data, shape)
        .map(Value::Tensor)
        .map_err(|msg| nc_error(builtin, &ERR_IO, msg))
}

fn char_value(text: String) -> Value {
    Value::CharArray(CharArray::new_row(&text))
}

fn cell_column(values: Vec<Value>, builtin: &'static str) -> BuiltinResult<Value> {
    let rows = values.len();
    crate::make_cell(values, rows, 1).map_err(|msg| nc_error(builtin, &ERR_IO, msg))
}

// ---------------------------------------------------------------- NetCDF types

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum NcType {
    Byte,
    Char,
    Short,
    Int,
    Float,
    Double,
    UByte,
    UShort,
    UInt,
    Int64,
    UInt64,
}

impl NcType {
    fn from_code(code: i32) -> Option<Self> {
        Some(match code {
            1 => NcType::Byte,
            2 => NcType::Char,
            3 => NcType::Short,
            4 => NcType::Int,
            5 => NcType::Float,
            6 => NcType::Double,
            7 => NcType::UByte,
            8 => NcType::UShort,
            9 => NcType::UInt,
            10 => NcType::Int64,
            11 => NcType::UInt64,
            _ => return None,
        })
    }

    fn code(self) -> i32 {
        match self {
            NcType::Byte => 1,
            NcType::Char => 2,
            NcType::Short => 3,
            NcType::Int => 4,
            NcType::Float => 5,
            NcType::Double => 6,
            NcType::UByte => 7,
            NcType::UShort => 8,
            NcType::UInt => 9,
            NcType::Int64 => 10,
            NcType::UInt64 => 11,
        }
    }

    fn size(self) -> usize {
        match self {
            NcType::Byte | NcType::Char | NcType::UByte => 1,
            NcType::Short | NcType::UShort => 2,
            NcType::Int | NcType::Float | NcType::UInt => 4,
            NcType::Double | NcType::Int64 | NcType::UInt64 => 8,
        }
    }

    fn matlab_name(self) -> &'static str {
        match self {
            NcType::Byte => "int8",
            NcType::Char => "char",
            NcType::Short => "int16",
            NcType::Int => "int32",
            NcType::Float => "single",
            NcType::Double => "double",
            NcType::UByte => "uint8",
            NcType::UShort => "uint16",
            NcType::UInt => "uint32",
            NcType::Int64 => "int64",
            NcType::UInt64 => "uint64",
        }
    }

    fn from_matlab_name(name: &str) -> Option<Self> {
        Some(match name.to_ascii_lowercase().as_str() {
            "double" | "nc_double" => NcType::Double,
            "single" | "float" | "nc_float" => NcType::Float,
            "int8" | "byte" | "nc_byte" => NcType::Byte,
            "uint8" | "nc_ubyte" => NcType::UByte,
            "int16" | "short" | "nc_short" => NcType::Short,
            "uint16" | "nc_ushort" => NcType::UShort,
            "int32" | "int" | "nc_int" => NcType::Int,
            "uint32" | "nc_uint" => NcType::UInt,
            "int64" | "nc_int64" => NcType::Int64,
            "uint64" | "nc_uint64" => NcType::UInt64,
            "char" | "nc_char" | "text" => NcType::Char,
            _ => return None,
        })
    }

    /// netCDF default fill value (NC_FILL_*), used when a variable is created.
    fn fill_value(self) -> f64 {
        match self {
            NcType::Byte => -127.0,
            NcType::Char => 0.0,
            NcType::Short => -32767.0,
            NcType::Int => -2147483647.0,
            NcType::Float | NcType::Double => 9.969_209_968_386_869_0e36,
            NcType::UByte => 255.0,
            NcType::UShort => 65535.0,
            NcType::UInt => 4294967295.0,
            NcType::Int64 => -9223372036854775806.0,
            NcType::UInt64 => 18446744073709551614.0,
        }
    }
}

#[derive(Clone, Debug)]
enum AttrData {
    Text(String),
    Numbers(Vec<f64>),
}

#[derive(Clone, Debug)]
struct NcAttr {
    name: String,
    ty: NcType,
    data: AttrData,
}

#[derive(Clone, Debug)]
struct NcDim {
    name: String,
    len: usize,
    unlimited: bool,
}

#[derive(Clone, Debug)]
struct NcVar {
    name: String,
    dims: Vec<usize>,
    attrs: Vec<NcAttr>,
    ty: NcType,
    numbers: Vec<f64>,
    text: String,
    vsize: usize,
    begin: u64,
    record: bool,
}

#[derive(Clone, Debug)]
struct NcFile {
    version: u8,
    numrecs: usize,
    dims: Vec<NcDim>,
    gatts: Vec<NcAttr>,
    vars: Vec<NcVar>,
}

impl NcFile {
    fn new(version: u8) -> Self {
        Self {
            version,
            numrecs: 0,
            dims: Vec::new(),
            gatts: Vec::new(),
            vars: Vec::new(),
        }
    }

    fn var_index(&self, name: &str) -> Option<usize> {
        self.vars.iter().position(|v| v.name == name)
    }

    fn dim_shape(&self, var: &NcVar) -> Vec<usize> {
        var.dims
            .iter()
            .enumerate()
            .map(|(pos, &dimid)| {
                if pos == 0 && var.record {
                    self.numrecs
                } else {
                    self.dims.get(dimid).map(|d| d.len).unwrap_or(0)
                }
            })
            .collect()
    }
}

// ---------------------------------------------------------------- byte cursor

struct Cursor<'a> {
    data: &'a [u8],
    pos: usize,
}

impl<'a> Cursor<'a> {
    fn new(data: &'a [u8]) -> Self {
        Self { data, pos: 0 }
    }

    fn take(&mut self, n: usize, builtin: &'static str) -> BuiltinResult<&'a [u8]> {
        let end = self.pos.checked_add(n).ok_or_else(|| {
            nc_error(builtin, &ERR_IO, format!("{builtin}: header offset overflow"))
        })?;
        if end > self.data.len() {
            return Err(nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: truncated NetCDF header"),
            ));
        }
        let slice = &self.data[self.pos..end];
        self.pos = end;
        Ok(slice)
    }

    fn u8(&mut self, builtin: &'static str) -> BuiltinResult<u8> {
        Ok(self.take(1, builtin)?[0])
    }

    fn u32(&mut self, builtin: &'static str) -> BuiltinResult<u32> {
        let bytes = self.take(4, builtin)?;
        Ok(u32::from_be_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]))
    }

    fn i32(&mut self, builtin: &'static str) -> BuiltinResult<i32> {
        Ok(self.u32(builtin)? as i32)
    }

    fn u64(&mut self, builtin: &'static str) -> BuiltinResult<u64> {
        let bytes = self.take(8, builtin)?;
        let mut buf = [0u8; 8];
        buf.copy_from_slice(bytes);
        Ok(u64::from_be_bytes(buf))
    }

    fn pad4(&mut self, builtin: &'static str) -> BuiltinResult<()> {
        let rem = self.pos % 4;
        if rem != 0 {
            self.take(4 - rem, builtin)?;
        }
        Ok(())
    }
}

struct Writer {
    out: Vec<u8>,
}

impl Writer {
    fn new() -> Self {
        Self { out: Vec::new() }
    }

    fn u8(&mut self, value: u8) {
        self.out.push(value);
    }

    fn u32(&mut self, value: u32) {
        self.out.extend_from_slice(&value.to_be_bytes());
    }

    fn i32(&mut self, value: i32) {
        self.u32(value as u32);
    }

    fn u64(&mut self, value: u64) {
        self.out.extend_from_slice(&value.to_be_bytes());
    }

    fn raw(&mut self, bytes: &[u8]) {
        self.out.extend_from_slice(bytes);
    }

    fn pad4(&mut self) {
        while self.out.len() % 4 != 0 {
            self.out.push(0);
        }
    }

    fn name(&mut self, name: &str) {
        let bytes = name.as_bytes();
        self.u32(bytes.len() as u32);
        self.raw(bytes);
        self.pad4();
    }
}

// ---------------------------------------------------------------- classic reader

const NC_DIMENSION: i32 = 10;
const NC_VARIABLE: i32 = 11;
const NC_ATTRIBUTE: i32 = 12;

fn read_name(cur: &mut Cursor, builtin: &'static str) -> BuiltinResult<String> {
    let len = cur.u32(builtin)? as usize;
    let bytes = cur.take(len, builtin)?;
    let text = String::from_utf8_lossy(bytes).to_string();
    cur.pad4(builtin)?;
    Ok(text)
}

fn read_numbers(bytes: &[u8], ty: NcType) -> Vec<f64> {
    match ty {
        NcType::Byte => bytes.iter().map(|&b| (b as i8) as f64).collect(),
        NcType::Char | NcType::UByte => bytes.iter().map(|&b| b as f64).collect(),
        NcType::Short => bytes
            .chunks_exact(2)
            .map(|c| i16::from_be_bytes([c[0], c[1]]) as f64)
            .collect(),
        NcType::UShort => bytes
            .chunks_exact(2)
            .map(|c| u16::from_be_bytes([c[0], c[1]]) as f64)
            .collect(),
        NcType::Int => bytes
            .chunks_exact(4)
            .map(|c| i32::from_be_bytes([c[0], c[1], c[2], c[3]]) as f64)
            .collect(),
        NcType::UInt => bytes
            .chunks_exact(4)
            .map(|c| u32::from_be_bytes([c[0], c[1], c[2], c[3]]) as f64)
            .collect(),
        NcType::Float => bytes
            .chunks_exact(4)
            .map(|c| f32::from_be_bytes([c[0], c[1], c[2], c[3]]) as f64)
            .collect(),
        NcType::Double => bytes
            .chunks_exact(8)
            .map(|c| {
                let mut buf = [0u8; 8];
                buf.copy_from_slice(c);
                f64::from_be_bytes(buf)
            })
            .collect(),
        NcType::Int64 => bytes
            .chunks_exact(8)
            .map(|c| {
                let mut buf = [0u8; 8];
                buf.copy_from_slice(c);
                i64::from_be_bytes(buf) as f64
            })
            .collect(),
        NcType::UInt64 => bytes
            .chunks_exact(8)
            .map(|c| {
                let mut buf = [0u8; 8];
                buf.copy_from_slice(c);
                u64::from_be_bytes(buf) as f64
            })
            .collect(),
    }
}

fn encode_numbers(values: &[f64], ty: NcType) -> Vec<u8> {
    match ty {
        NcType::Byte => values.iter().map(|&v| (v as i8) as u8).collect(),
        NcType::Char | NcType::UByte => values.iter().map(|&v| v as u8).collect(),
        NcType::Short => values
            .iter()
            .flat_map(|&v| (v as i16).to_be_bytes())
            .collect(),
        NcType::UShort => values
            .iter()
            .flat_map(|&v| (v as u16).to_be_bytes())
            .collect(),
        NcType::Int => values
            .iter()
            .flat_map(|&v| (v as i32).to_be_bytes())
            .collect(),
        NcType::UInt => values
            .iter()
            .flat_map(|&v| (v as u32).to_be_bytes())
            .collect(),
        NcType::Float => values
            .iter()
            .flat_map(|&v| (v as f32).to_be_bytes())
            .collect(),
        NcType::Double => values.iter().flat_map(|&v| v.to_be_bytes()).collect(),
        NcType::Int64 => values
            .iter()
            .flat_map(|&v| (v as i64).to_be_bytes())
            .collect(),
        NcType::UInt64 => values
            .iter()
            .flat_map(|&v| (v as u64).to_be_bytes())
            .collect(),
    }
}

fn read_attr_list(cur: &mut Cursor, builtin: &'static str) -> BuiltinResult<Vec<NcAttr>> {
    let tag = cur.i32(builtin)?;
    let count = cur.u32(builtin)? as usize;
    if tag == 0 {
        return Ok(Vec::new());
    }
    if tag != NC_ATTRIBUTE {
        return Err(nc_error(
            builtin,
            &ERR_IO,
            format!("{builtin}: malformed attribute list (tag {tag})"),
        ));
    }
    let mut attrs = Vec::with_capacity(count);
    for _ in 0..count {
        let name = read_name(cur, builtin)?;
        let code = cur.i32(builtin)?;
        let ty = NcType::from_code(code).ok_or_else(|| {
            nc_error(
                builtin,
                &ERR_UNSUPPORTED,
                format!("{builtin}: unsupported attribute type code {code}"),
            )
        })?;
        let nelems = cur.u32(builtin)? as usize;
        let bytes = cur.take(nelems.saturating_mul(ty.size()), builtin)?;
        let data = if ty == NcType::Char {
            AttrData::Text(String::from_utf8_lossy(bytes).to_string())
        } else {
            AttrData::Numbers(read_numbers(bytes, ty))
        };
        cur.pad4(builtin)?;
        attrs.push(NcAttr { name, ty, data });
    }
    Ok(attrs)
}

fn parse_classic(builtin: &'static str, bytes: &[u8]) -> BuiltinResult<NcFile> {
    let mut cur = Cursor::new(bytes);
    let magic = cur.take(3, builtin)?;
    if magic != b"CDF" {
        return Err(nc_error(
            builtin,
            &ERR_UNSUPPORTED,
            format!("{builtin}: not a NetCDF classic file"),
        ));
    }
    let version = cur.u8(builtin)?;
    if version != 1 && version != 2 {
        return Err(nc_error(
            builtin,
            &ERR_UNSUPPORTED,
            format!("{builtin}: NetCDF version {version} is not supported"),
        ));
    }
    let numrecs = cur.u32(builtin)? as usize;

    let mut file = NcFile::new(version);
    file.numrecs = numrecs;

    let dim_tag = cur.i32(builtin)?;
    let dim_count = cur.u32(builtin)? as usize;
    if dim_tag != 0 {
        if dim_tag != NC_DIMENSION {
            return Err(nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: malformed dimension list (tag {dim_tag})"),
            ));
        }
        for _ in 0..dim_count {
            let name = read_name(&mut cur, builtin)?;
            let len = cur.u32(builtin)? as usize;
            file.dims.push(NcDim {
                name,
                len,
                unlimited: len == 0,
            });
        }
    }
    file.gatts = read_attr_list(&mut cur, builtin)?;

    let var_tag = cur.i32(builtin)?;
    let var_count = cur.u32(builtin)? as usize;
    if var_tag != 0 {
        if var_tag != NC_VARIABLE {
            return Err(nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: malformed variable list (tag {var_tag})"),
            ));
        }
        for _ in 0..var_count {
            let name = read_name(&mut cur, builtin)?;
            let ndims = cur.u32(builtin)? as usize;
            let mut dims = Vec::with_capacity(ndims);
            for _ in 0..ndims {
                dims.push(cur.u32(builtin)? as usize);
            }
            let attrs = read_attr_list(&mut cur, builtin)?;
            let code = cur.i32(builtin)?;
            let ty = NcType::from_code(code).ok_or_else(|| {
                nc_error(
                    builtin,
                    &ERR_UNSUPPORTED,
                    format!("{builtin}: unsupported variable type code {code}"),
                )
            })?;
            let vsize = cur.u32(builtin)? as usize;
            let begin = if version == 2 {
                cur.u64(builtin)?
            } else {
                cur.u32(builtin)? as u64
            };
            let record = !dims.is_empty() && file.dims.get(dims[0]).is_some_and(|d| d.unlimited);
            file.vars.push(NcVar {
                name,
                dims,
                attrs,
                ty,
                numbers: Vec::new(),
                text: String::new(),
                vsize,
                begin,
                record,
            });
        }
    }

    load_classic_data(builtin, bytes, &mut file)?;
    Ok(file)
}

fn padded(value: usize) -> usize {
    (value + 3) & !3
}

fn load_classic_data(
    builtin: &'static str,
    bytes: &[u8],
    file: &mut NcFile,
) -> BuiltinResult<()> {
    let record_vars: Vec<usize> = file
        .vars
        .iter()
        .enumerate()
        .filter(|(_, v)| v.record)
        .map(|(idx, _)| idx)
        .collect();
    let recsize: usize = record_vars
        .iter()
        .map(|&idx| padded(file.vars[idx].vsize))
        .sum();

    for idx in 0..file.vars.len() {
        let (ty, vsize, begin, record) = {
            let var = &file.vars[idx];
            (var.ty, var.vsize, var.begin, var.record)
        };
        let shape = file.dim_shape(&file.vars[idx]);
        let count: usize = shape.iter().product::<usize>().max(1);
        let elem_size = ty.size();

        let mut payload = Vec::with_capacity(count * elem_size);
        if record {
            let mut offset = begin as usize;
            for &other in &record_vars {
                if other == idx {
                    break;
                }
                offset += padded(file.vars[other].vsize);
            }
            let slab = if shape.len() > 1 {
                shape[1..].iter().product::<usize>().max(1)
            } else {
                1
            };
            for rec in 0..file.numrecs {
                let start = offset + rec * recsize;
                let end = start + slab * elem_size;
                if end > bytes.len() {
                    return Err(nc_error(
                        builtin,
                        &ERR_IO,
                        format!("{builtin}: variable '{}' extends past end of file", file.vars[idx].name),
                    ));
                }
                payload.extend_from_slice(&bytes[start..end]);
            }
        } else {
            let padded_len = vsize.max(count * elem_size);
            let start = begin as usize;
            let end = start + padded_len;
            if end > bytes.len() {
                return Err(nc_error(
                    builtin,
                    &ERR_IO,
                    format!("{builtin}: variable '{}' extends past end of file", file.vars[idx].name),
                ));
            }
            payload.extend_from_slice(&bytes[start..start + count * elem_size]);
        }

        if ty == NcType::Char {
            let mut text = String::from_utf8_lossy(&payload).to_string();
            while text.ends_with('\0') || text.ends_with(' ') {
                text.pop();
            }
            file.vars[idx].text = text;
        } else {
            file.vars[idx].numbers = read_numbers(&payload, ty);
        }
    }
    Ok(())
}

fn read_file(path: &Path, builtin: &'static str) -> BuiltinResult<Vec<u8>> {
    fs::read(path).map_err(|err| {
        nc_error(
            builtin,
            &ERR_IO,
            format!("{builtin}: unable to read '{}': {err}", path.display()),
        )
    })
}

fn is_hdf5(bytes: &[u8]) -> bool {
    bytes.starts_with(&[0x89, b'H', b'D', b'F', b'\r', b'\n', 0x1a, b'\n'])
}

// ---------------------------------------------------------------- classic writer

fn serialize_classic(builtin: &'static str, file: &NcFile) -> BuiltinResult<Vec<u8>> {
    // Header size does not depend on the offset values (fixed width), so lay out
    // the header twice: once to learn its length, then with final offsets.
    let mut header = build_header(builtin, file, 0)?;
    let mut cursor = header.len();
    let mut begins = Vec::with_capacity(file.vars.len());
    for var in &file.vars {
        begins.push(cursor as u64);
        cursor += padded(var.vsize);
    }
    header = build_header_with(builtin, file, Some(&begins))?;

    let mut out = header;
    for (idx, var) in file.vars.iter().enumerate() {
        let start = begins[idx] as usize;
        out.resize(start, 0);
        let payload = if var.ty == NcType::Char {
            var.text.as_bytes().to_vec()
        } else {
            encode_numbers(&var.numbers, var.ty)
        };
        out.extend_from_slice(&payload);
        while out.len() % 4 != 0 {
            out.push(0);
        }
    }
    Ok(out)
}

fn build_header(
    builtin: &'static str,
    file: &NcFile,
    _placeholder: u64,
) -> BuiltinResult<Vec<u8>> {
    build_header_with(builtin, file, None)
}

fn build_header_with(
    builtin: &'static str,
    file: &NcFile,
    begins: Option<&[u64]>,
) -> BuiltinResult<Vec<u8>> {
    let mut w = Writer::new();
    w.raw(b"CDF");
    w.u8(file.version);
    if file.version != 1 && file.version != 2 {
        return Err(nc_error(
            builtin,
            &ERR_UNSUPPORTED,
            format!("{builtin}: cannot write NetCDF version {}", file.version),
        ));
    }
    w.u32(file.numrecs as u32);

    if file.dims.is_empty() {
        w.i32(0);
        w.u32(0);
    } else {
        w.i32(NC_DIMENSION);
        w.u32(file.dims.len() as u32);
        for dim in &file.dims {
            w.name(&dim.name);
            w.u32(if dim.unlimited { 0 } else { dim.len as u32 });
        }
    }

    write_attrs(&mut w, &file.gatts);

    if file.vars.is_empty() {
        w.i32(0);
        w.u32(0);
    } else {
        w.i32(NC_VARIABLE);
        w.u32(file.vars.len() as u32);
        for (idx, var) in file.vars.iter().enumerate() {
            w.name(&var.name);
            w.u32(var.dims.len() as u32);
            for &dimid in &var.dims {
                w.u32(dimid as u32);
            }
            write_attrs(&mut w, &var.attrs);
            w.i32(var.ty.code());
            w.u32(var.vsize as u32);
            let begin = begins.map(|b| b[idx]).unwrap_or(0);
            if file.version == 2 {
                w.u64(begin);
            } else {
                w.u32(begin as u32);
            }
        }
    }
    Ok(w.out)
}

fn write_attrs(w: &mut Writer, attrs: &[NcAttr]) {
    if attrs.is_empty() {
        w.i32(0);
        w.u32(0);
        return;
    }
    w.i32(NC_ATTRIBUTE);
    w.u32(attrs.len() as u32);
    for attr in attrs {
        w.name(&attr.name);
        w.i32(attr.ty.code());
        match &attr.data {
            AttrData::Text(text) => {
                w.u32(text.len() as u32);
                w.raw(text.as_bytes());
                w.pad4();
            }
            AttrData::Numbers(values) => {
                w.u32(values.len() as u32);
                w.raw(&encode_numbers(values, attr.ty));
                w.pad4();
            }
        }
    }
}

fn write_file(path: &Path, bytes: &[u8], builtin: &'static str) -> BuiltinResult<()> {
    fs::write(path, bytes).map_err(|err| {
        nc_error(
            builtin,
            &ERR_IO,
            format!("{builtin}: unable to write '{}': {err}", path.display()),
        )
    })
}

// ---------------------------------------------------------------- selection

fn selection_indices(
    start: Option<&[f64]>,
    count: Option<&[f64]>,
    stride: Option<&[f64]>,
    shape: &[usize],
    builtin: &'static str,
) -> BuiltinResult<Vec<Vec<usize>>> {
    let rank = shape.len();
    for (label, values) in [("START", start), ("COUNT", count), ("STRIDE", stride)] {
        if let Some(values) = values {
            if !values.is_empty() && values.len() != rank {
                return Err(nc_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!(
                        "{builtin}: {label} must contain one element per variable dimension ({rank})"
                    ),
                ));
            }
        }
    }
    let mut out = Vec::with_capacity(rank);
    for dim in 0..rank {
        let len = shape[dim];
        let s = start
            .and_then(|v| v.get(dim).copied())
            .unwrap_or(1.0);
        let c = count
            .and_then(|v| v.get(dim).copied())
            .unwrap_or(len as f64);
        let st = stride
            .and_then(|v| v.get(dim).copied())
            .unwrap_or(1.0);
        if !(s.is_finite() && c.is_finite() && st.is_finite()) || s < 1.0 || c < 0.0 || st < 1.0 {
            return Err(nc_error(
                builtin,
                &ERR_ARGUMENT,
                format!("{builtin}: start, count, and stride must be positive"),
            ));
        }
        let first = (s as usize) - 1;
        let mut indices = Vec::with_capacity(c as usize);
        for k in 0..(c as usize) {
            let idx = first + k * (st as usize);
            if idx >= len {
                return Err(nc_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!("{builtin}: selection exceeds variable extent"),
                ));
            }
            indices.push(idx);
        }
        out.push(indices);
    }
    Ok(out)
}

fn apply_selection(
    values: &[f64],
    shape: &[usize],
    picks: &[Vec<usize>],
) -> (Vec<f64>, Vec<usize>) {
    if picks.is_empty() {
        return (values.to_vec(), shape.to_vec());
    }
    let out_shape: Vec<usize> = picks.iter().map(|p| p.len()).collect();
    let total: usize = out_shape.iter().product::<usize>().max(1);
    let mut out = Vec::with_capacity(total);
    let mut counter = vec![0usize; picks.len()];
    for _ in 0..total {
        let mut linear = 0usize;
        let mut stride = 1usize;
        for dim in 0..picks.len() {
            linear += picks[dim][counter[dim]] * stride;
            stride *= shape[dim];
        }
        out.push(values.get(linear).copied().unwrap_or(0.0));
        // increment column-major counter
        for dim in 0..counter.len() {
            counter[dim] += 1;
            if counter[dim] < out_shape[dim] {
                break;
            }
            counter[dim] = 0;
        }
    }
    (out, out_shape)
}

// ---------------------------------------------------------------- HDF5 (NetCDF-4) reads

#[cfg(not(target_arch = "wasm32"))]
mod nc4 {
    use std::str::FromStr;

    use super::*;

    pub fn read_variable(
        builtin: &'static str,
        path: &Path,
        name: &str,
        rest: &[Value],
    ) -> BuiltinResult<Value> {
        let file = hdf5::File::open(path).map_err(|err| {
            nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: unable to open '{}': {err}", path.display()),
            )
        })?;
        let dataset = file.dataset(name).map_err(|err| {
            nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: unable to open variable '{name}': {err}"),
            )
        })?;
        let shape = dataset.shape();
        let values = dataset.read_raw::<f64>().map_err(|err| {
            nc_error(
                builtin,
                &ERR_UNSUPPORTED,
                format!("{builtin}: variable '{name}' is not numeric: {err}"),
            )
        })?;
        let start = rest.first().and_then(value_numbers);
        let count = rest.get(1).and_then(value_numbers);
        let stride = rest.get(2).and_then(value_numbers);
        let picks = selection_indices(
            start.as_deref(),
            count.as_deref(),
            stride.as_deref(),
            &shape,
            builtin,
        )?;
        let (data, out_shape) = apply_selection(&values, &shape, &picks);
        tensor_value(data, out_shape, builtin)
    }

    pub fn read_attribute(
        builtin: &'static str,
        path: &Path,
        location: &str,
        attribute: &str,
    ) -> BuiltinResult<Value> {
        let file = hdf5::File::open(path).map_err(|err| {
            nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: unable to open '{}': {err}", path.display()),
            )
        })?;
        let attr = if location == "/" || location.is_empty() {
            file.attr(attribute)
        } else {
            file.dataset(location)
                .and_then(|dataset| dataset.attr(attribute))
        };
        let attr = attr.map_err(|err| {
            nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: unable to read attribute '{attribute}': {err}"),
            )
        })?;
        if let Ok(text) = attr.read_raw::<hdf5::types::VarLenUnicode>() {
            let joined: String = text.iter().map(|v| v.as_str()).collect();
            return Ok(char_value(joined));
        }
        let values = attr.read_raw::<f64>().map_err(|err| {
            nc_error(
                builtin,
                &ERR_UNSUPPORTED,
                format!("{builtin}: attribute '{attribute}' is not numeric: {err}"),
            )
        })?;
        let shape = attr.shape();
        tensor_value(values, shape, builtin)
    }

    fn put_attribute(
        builtin: &'static str,
        target: &hdf5::Location,
        attribute: &str,
        value: &Value,
    ) -> BuiltinResult<()> {
        if let Some(numbers) = value_numbers(value) {
            let array = ndarray::Array1::from_vec(numbers);
            target
                .new_attr::<f64>()
                .shape(array.shape())
                .create(attribute)
                .and_then(|attr| attr.write(&array))
                .map_err(|err| {
                    nc_error(
                        builtin,
                        &ERR_IO,
                        format!("{builtin}: unable to write attribute '{attribute}': {err}"),
                    )
                })?;
        } else {
            let text = string_scalar(value, builtin, "attribute value")?;
            let encoded = hdf5::types::VarLenUnicode::from_str(&text).map_err(|_| {
                nc_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!("{builtin}: attribute value is not valid Unicode"),
                )
            })?;
            target
                .new_attr::<hdf5::types::VarLenUnicode>()
                .shape(())
                .create(attribute)
                .and_then(|attr| attr.write_scalar(&encoded))
                .map_err(|err| {
                    nc_error(
                        builtin,
                        &ERR_IO,
                        format!("{builtin}: unable to write attribute '{attribute}': {err}"),
                    )
                })?;
        }
        Ok(())
    }

    pub fn write_attribute(
        builtin: &'static str,
        path: &Path,
        location: &str,
        attribute: &str,
        value: &Value,
    ) -> BuiltinResult<()> {
        let file = hdf5::File::open_rw(path).map_err(|err| {
            nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: unable to open '{}': {err}", path.display()),
            )
        })?;
        if location == "/" || location.is_empty() {
            put_attribute(builtin, &file, attribute, value)
        } else {
            let dataset = file.dataset(location).map_err(|err| {
                nc_error(
                    builtin,
                    &ERR_IO,
                    format!("{builtin}: unable to open variable '{location}': {err}"),
                )
            })?;
            put_attribute(builtin, &dataset, attribute, value)
        }
    }
}

#[cfg(target_arch = "wasm32")]
mod nc4 {
    use super::*;

    pub fn read_variable(
        builtin: &'static str,
        _path: &Path,
        _name: &str,
        _rest: &[Value],
    ) -> BuiltinResult<Value> {
        Err(nc_error(
            builtin,
            &ERR_UNSUPPORTED,
            format!("{builtin}: NetCDF-4 reading requires the native HDF5 library"),
        ))
    }

    pub fn read_attribute(
        builtin: &'static str,
        _path: &Path,
        _location: &str,
        _attribute: &str,
    ) -> BuiltinResult<Value> {
        Err(nc_error(
            builtin,
            &ERR_UNSUPPORTED,
            format!("{builtin}: NetCDF-4 reading requires the native HDF5 library"),
        ))
    }

    pub fn write_attribute(
        builtin: &'static str,
        _path: &Path,
        _location: &str,
        _attribute: &str,
        _value: &Value,
    ) -> BuiltinResult<()> {
        Err(nc_error(
            builtin,
            &ERR_UNSUPPORTED,
            format!("{builtin}: NetCDF-4 writing requires the native HDF5 library"),
        ))
    }
}

// ---------------------------------------------------------------- entry points

#[runtime_builtin(
    name = "ncread",
    category = "io/netcdf",
    summary = "Read a variable from a NetCDF file.",
    keywords = "ncread,netcdf,variable,file,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCRED_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn ncread_builtin(filename: Value, varname: Value, rest: Vec<Value>) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCRED_NAME).await?;
    let varname = gather(&varname, NCRED_NAME).await?;
    let rest = gather_args(NCRED_NAME, &rest).await?;
    let path = resolve_path(&filename, NCRED_NAME)?;
    let name = string_scalar(&varname, NCRED_NAME, "variable name")?;
    let bytes = read_file(&path, NCRED_NAME)?;

    if is_hdf5(&bytes) {
        return nc4::read_variable(NCRED_NAME, &path, name.trim_start_matches('/'), &rest);
    }

    let file = parse_classic(NCRED_NAME, &bytes)?;
    let idx = file.var_index(&name).ok_or_else(|| {
        nc_error(
            NCRED_NAME,
            &ERR_ARGUMENT,
            format!("{NCRED_NAME}: variable '{name}' not found"),
        )
    })?;
    let shape = file.dim_shape(&file.vars[idx]);
    if file.vars[idx].ty == NcType::Char {
        return Ok(char_value(file.vars[idx].text.clone()));
    }
    let start = rest.first().and_then(value_numbers);
    let count = rest.get(1).and_then(value_numbers);
    let stride = rest.get(2).and_then(value_numbers);
    let picks = selection_indices(
        start.as_deref(),
        count.as_deref(),
        stride.as_deref(),
        &shape,
        NCRED_NAME,
    )?;
    let (data, out_shape) = apply_selection(&file.vars[idx].numbers, &shape, &picks);
    tensor_value(data, out_shape, NCRED_NAME)
}

#[runtime_builtin(
    name = "ncinfo",
    category = "io/netcdf",
    summary = "Return NetCDF file or variable metadata.",
    keywords = "ncinfo,netcdf,metadata,file,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCINFO_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn ncinfo_builtin(filename: Value, rest: Vec<Value>) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCINFO_NAME).await?;
    let rest = gather_args(NCINFO_NAME, &rest).await?;
    let path = resolve_path(&filename, NCINFO_NAME)?;
    let bytes = read_file(&path, NCINFO_NAME)?;

    if is_hdf5(&bytes) {
        return info_hdf5(NCINFO_NAME, &path, rest.first());
    }

    let file = parse_classic(NCINFO_NAME, &bytes)?;
    if let Some(target) = rest.first() {
        let name = string_scalar(target, NCINFO_NAME, "variable name")?;
        let idx = file.var_index(&name).ok_or_else(|| {
            nc_error(
                NCINFO_NAME,
                &ERR_ARGUMENT,
                format!("{NCINFO_NAME}: variable '{name}' not found"),
            )
        })?;
        return Ok(Value::Struct(var_info(NCINFO_NAME, &file, idx)?));
    }

    let mut info = StructValue::new();
    info.insert(
        "Filename",
        Value::String(path.display().to_string()),
    );
    let mut dims = Vec::new();
    for dim in &file.dims {
        let mut st = StructValue::new();
        st.insert("Name", Value::String(dim.name.clone()));
        st.insert("Length", Value::Num(dim.len as f64));
        st.insert("Unlimited", Value::Bool(dim.unlimited));
        dims.push(Value::Struct(st));
    }
    info.insert("Dimensions", cell_column(dims, NCINFO_NAME)?);

    let mut vars = Vec::new();
    for idx in 0..file.vars.len() {
        vars.push(Value::Struct(var_info(NCINFO_NAME, &file, idx)?));
    }
    info.insert("Variables", cell_column(vars, NCINFO_NAME)?);
    info.insert("Attributes", attrs_value(&file.gatts, NCINFO_NAME)?);
    info.insert("Format", Value::String(format!("classic{}", file.version)));
    Ok(Value::Struct(info))
}

fn var_info(
    builtin: &'static str,
    file: &NcFile,
    idx: usize,
) -> BuiltinResult<StructValue> {
    let var = &file.vars[idx];
    let shape = file.dim_shape(var);
    let mut st = StructValue::new();
    st.insert("Name", Value::String(var.name.clone()));
    st.insert(
        "Datatype",
        Value::String(var.ty.matlab_name().to_string()),
    );
    let mut dim_names = Vec::new();
    for &dimid in &var.dims {
        dim_names.push(Value::String(
            file.dims
                .get(dimid)
                .map(|d| d.name.clone())
                .unwrap_or_default(),
        ));
    }
    st.insert("Dimensions", cell_column(dim_names, builtin)?);
    st.insert("Size", shape_value(&shape, builtin)?);
    st.insert("Attributes", attrs_value(&var.attrs, builtin)?);
    Ok(st)
}

fn attrs_value(attrs: &[NcAttr], builtin: &'static str) -> BuiltinResult<Value> {
    let mut out = Vec::with_capacity(attrs.len());
    for attr in attrs {
        let mut st = StructValue::new();
        st.insert("Name", Value::String(attr.name.clone()));
        st.insert("Datatype", Value::String(attr.ty.matlab_name().to_string()));
        st.insert("Value", attr_value(&attr.data, builtin)?);
        out.push(Value::Struct(st));
    }
    cell_column(out, builtin)
}

fn attr_value(data: &AttrData, builtin: &'static str) -> BuiltinResult<Value> {
    match data {
        AttrData::Text(text) => Ok(char_value(text.clone())),
        AttrData::Numbers(values) => tensor_value(values.clone(), vec![1, values.len()], builtin),
    }
}

fn shape_value(shape: &[usize], builtin: &'static str) -> BuiltinResult<Value> {
    if shape.is_empty() {
        return Ok(Value::Num(1.0));
    }
    let rank = shape.len();
    Tensor::new(
        shape.iter().map(|&v| v as f64).collect(),
        vec![1, rank],
    )
    .map(Value::Tensor)
    .map_err(|msg| nc_error(builtin, &ERR_IO, msg))
}

#[cfg(not(target_arch = "wasm32"))]
fn info_hdf5(
    builtin: &'static str,
    path: &Path,
    target: Option<&Value>,
) -> BuiltinResult<Value> {
    let file = hdf5::File::open(path).map_err(|err| {
        nc_error(
            builtin,
            &ERR_IO,
            format!("{builtin}: unable to open '{}': {err}", path.display()),
        )
    })?;
    let names: Vec<String> = file.member_names().unwrap_or_default();

    if let Some(target) = target {
        let name = string_scalar(target, builtin, "variable name")?;
        let dataset = file.dataset(&name).map_err(|err| {
            nc_error(
                builtin,
                &ERR_IO,
                format!("{builtin}: unable to open variable '{name}': {err}"),
            )
        })?;
        let shape = dataset.shape();
        let mut st = StructValue::new();
        st.insert("Name", Value::String(name));
        st.insert("Size", shape_value(&shape, builtin)?);
        let attrs = hdf5_attrs(&file, Some(&dataset), builtin)?;
        st.insert("Attributes", attrs);
        return Ok(Value::Struct(st));
    }

    let mut dims = Vec::new();
    let mut vars = Vec::new();
    for name in names {
        let Ok(dataset) = file.dataset(&name) else {
            continue;
        };
        let is_scale = dataset
            .attr("CLASS")
            .and_then(|attr| attr.read_scalar::<hdf5::types::VarLenUnicode>())
            .map(|text| text.as_str().contains("DIMENSION_SCALE"))
            .unwrap_or(false);
        let shape = dataset.shape();
        if is_scale {
            let mut st = StructValue::new();
            st.insert("Name", Value::String(name));
            st.insert("Length", Value::Num(shape.first().copied().unwrap_or(1) as f64));
            st.insert("Unlimited", Value::Bool(false));
            dims.push(Value::Struct(st));
        } else {
            let mut st = StructValue::new();
            st.insert("Name", Value::String(name));
            st.insert("Size", shape_value(&shape, builtin)?);
            vars.push(Value::Struct(st));
        }
    }

    let mut info = StructValue::new();
    info.insert("Filename", Value::String(path.display().to_string()));
    info.insert("Dimensions", cell_column(dims, builtin)?);
    info.insert("Variables", cell_column(vars, builtin)?);
    info.insert("Attributes", cell_column(Vec::new(), builtin)?);
    info.insert("Format", Value::String("netcdf4".to_string()));
    Ok(Value::Struct(info))
}

#[cfg(target_arch = "wasm32")]
fn info_hdf5(
    builtin: &'static str,
    _path: &Path,
    _target: Option<&Value>,
) -> BuiltinResult<Value> {
    Err(nc_error(
        builtin,
        &ERR_UNSUPPORTED,
        format!("{builtin}: NetCDF-4 reading requires the native HDF5 library"),
    ))
}

#[cfg(not(target_arch = "wasm32"))]
fn hdf5_attrs(
    file: &hdf5::File,
    dataset: Option<&hdf5::Dataset>,
    builtin: &'static str,
) -> BuiltinResult<Value> {
    let names: Vec<String> = match dataset {
        Some(ds) => ds.attr_names().unwrap_or_default(),
        None => file.attr_names().unwrap_or_default(),
    };
    let mut out = Vec::new();
    for name in names {
        let mut st = StructValue::new();
        st.insert("Name", Value::String(name));
        out.push(Value::Struct(st));
    }
    cell_column(out, builtin)
}

// ---------------------------------------------------------------- nccreate / ncwrite

struct CreateOptions {
    dims: Vec<(String, usize)>,
    ty: NcType,
    format: u8,
}

fn parse_create_options(builtin: &'static str, rest: &[Value]) -> BuiltinResult<CreateOptions> {
    let mut opts = CreateOptions {
        dims: Vec::new(),
        ty: NcType::Double,
        format: 1,
    };
    let mut pos = 0usize;
    while pos < rest.len() {
        let name = string_scalar(&rest[pos], builtin, "option name")?;
        let value = rest.get(pos + 1).ok_or_else(|| {
            nc_error(
                builtin,
                &ERR_ARGUMENT,
                format!("{builtin}: option '{name}' is missing its value"),
            )
        })?;
        match name.to_ascii_lowercase().as_str() {
            "dimensions" => {
                opts.dims = parse_dimensions(builtin, value)?;
            }
            "datatype" => {
                let text = string_scalar(value, builtin, "Datatype")?;
                opts.ty = NcType::from_matlab_name(&text).ok_or_else(|| {
                    nc_error(
                        builtin,
                        &ERR_UNSUPPORTED,
                        format!("{builtin}: unsupported Datatype '{text}'"),
                    )
                })?;
            }
            "format" => {
                let text = string_scalar(value, builtin, "Format")?;
                opts.format = match text.to_ascii_lowercase().as_str() {
                    "classic" => 1,
                    "64bit" | "64-bit" => 2,
                    "netcdf4" | "netcdf-4" => {
                        return Err(nc_error(
                            builtin,
                            &ERR_UNSUPPORTED,
                            format!(
                                "{builtin}: writing NetCDF-4 files is not supported (use 'classic')"
                            ),
                        ))
                    }
                    other => {
                        return Err(nc_error(
                            builtin,
                            &ERR_ARGUMENT,
                            format!("{builtin}: unknown Format '{other}'"),
                        ))
                    }
                };
            }
            _ => {
                return Err(nc_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!("{builtin}: unknown option '{name}'"),
                ))
            }
        }
        pos += 2;
    }
    Ok(opts)
}

fn cell_entries(builtin: &'static str, value: &Value) -> BuiltinResult<Vec<Value>> {
    match value {
        Value::Cell(cell) => {
            let mut out = Vec::with_capacity(cell.data.len());
            for item in &cell.data {
                out.push(item.clone());
            }
            Ok(out)
        }
        _ => Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: 'Dimensions' must be a cell array of name/size pairs"),
        )),
    }
}

fn parse_dimensions(builtin: &'static str, value: &Value) -> BuiltinResult<Vec<(String, usize)>> {
    let entries = cell_entries(builtin, value)?;
    if entries.len() % 2 != 0 {
        return Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: 'Dimensions' must contain name/size pairs"),
        ));
    }
    let mut out = Vec::new();
    let mut pos = 0;
    while pos + 1 < entries.len() {
        let name = string_scalar(&entries[pos], builtin, "dimension name")?;
        let size = value_numbers(&entries[pos + 1]).and_then(|v| v.first().copied());
        let size = size.ok_or_else(|| {
            nc_error(
                builtin,
                &ERR_ARGUMENT,
                format!("{builtin}: dimension '{name}' size must be numeric"),
            )
        })?;
        if size < 0.0 {
            return Err(nc_error(
                builtin,
                &ERR_ARGUMENT,
                format!("{builtin}: dimension '{name}' size must be non-negative"),
            ));
        }
        out.push((name, size as usize));
        pos += 2;
    }
    Ok(out)
}

#[runtime_builtin(
    name = "nccreate",
    category = "io/netcdf",
    summary = "Create a NetCDF variable in a classic NetCDF file.",
    keywords = "nccreate,netcdf,variable,file,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCCREATE_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn nccreate_builtin(
    filename: Value,
    varname: Value,
    rest: Vec<Value>,
) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCCREATE_NAME).await?;
    let varname = gather(&varname, NCCREATE_NAME).await?;
    let rest = gather_args(NCCREATE_NAME, &rest).await?;
    let path = resolve_path(&filename, NCCREATE_NAME)?;
    let name = string_scalar(&varname, NCCREATE_NAME, "variable name")?;
    create_variable(NCCREATE_NAME, &path, &name, &rest)?;
    Ok(Value::OutputList(Vec::new()))
}

fn create_variable(
    builtin: &'static str,
    path: &Path,
    name: &str,
    rest: &[Value],
) -> BuiltinResult<()> {
    let opts = parse_create_options(builtin, rest)?;

    let mut file = if path.exists() {
        let bytes = read_file(path, builtin)?;
        if is_hdf5(&bytes) {
            return Err(nc_error(
                builtin,
                &ERR_UNSUPPORTED,
                format!("{builtin}: appending to NetCDF-4 files is not supported"),
            ));
        }
        parse_classic(builtin, &bytes)?
    } else {
        NcFile::new(opts.format)
    };
    if file.version != opts.format {
        return Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!(
                "{builtin}: existing file uses format version {} but '{}' was requested",
                file.version, opts.format
            ),
        ));
    }
    if file.var_index(name).is_some() {
        return Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: variable '{name}' already exists"),
        ));
    }

    let mut dim_ids = Vec::with_capacity(opts.dims.len());
    for (dim_name, len) in &opts.dims {
        let existing = file.dims.iter().position(|d| &d.name == dim_name);
        match existing {
            Some(idx) => {
                if file.dims[idx].len != *len {
                    return Err(nc_error(
                        builtin,
                        &ERR_ARGUMENT,
                        format!(
                            "{builtin}: dimension '{dim_name}' already exists with length {}",
                            file.dims[idx].len
                        ),
                    ));
                }
                dim_ids.push(idx);
            }
            None => {
                file.dims.push(NcDim {
                    name: dim_name.clone(),
                    len: *len,
                    unlimited: false,
                });
                dim_ids.push(file.dims.len() - 1);
            }
        }
    }

    let elems: usize = opts
        .dims
        .iter()
        .map(|(_, len)| *len)
        .product::<usize>()
        .max(1);
    let vsize = padded(elems * opts.ty.size());
    file.vars.push(NcVar {
        name: name.to_string(),
        dims: dim_ids,
        attrs: Vec::new(),
        ty: opts.ty,
        numbers: vec![opts.ty.fill_value(); elems],
        text: String::new(),
        vsize,
        begin: 0,
        record: false,
    });

    let bytes = serialize_classic(builtin, &file)?;
    write_file(path, &bytes, builtin)?;
    Ok(())
}

fn store_values_in_var(
    builtin: &'static str,
    file: &mut NcFile,
    idx: usize,
    data: &Value,
    start: Option<&[f64]>,
) -> BuiltinResult<()> {
    let ty = file.vars[idx].ty;
    let shape = file.dim_shape(&file.vars[idx]);
    let total: usize = shape.iter().product::<usize>().max(1);

    if ty == NcType::Char {
        let text = match data {
            Value::CharArray(ca) => ca.data.iter().collect::<String>(),
            other => string_scalar(other, builtin, "character data")?,
        };
        let mut buf: Vec<u8> = file.vars[idx].text.clone().into_bytes();
        buf.resize(total, b' ');
        let offset = start
            .and_then(|v| v.first().copied())
            .map(|s| (s.max(1.0) as usize) - 1)
            .unwrap_or(0);
        for (pos, byte) in text.bytes().enumerate() {
            let slot = offset + pos;
            if slot >= buf.len() {
                return Err(nc_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!("{builtin}: character data exceeds variable extent"),
                ));
            }
            buf[slot] = byte;
        }
        file.vars[idx].text = String::from_utf8_lossy(&buf).to_string();
        return Ok(());
    }

    let numbers = value_numbers(data).ok_or_else(|| {
        nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: data must be numeric"),
        )
    })?;
    if numbers.len() > total {
        return Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!(
                "{builtin}: data has {} elements but the variable holds {total}",
                numbers.len()
            ),
        ));
    }
    // MATLAB semantics: DATA is written as a hyperslab whose shape is the shape
    // of DATA itself, anchored at START (one-based).  A 1x3 row vector written
    // at start [2 1] therefore fills v(2,1:3), not a column-major run.
    let data_shape = match data {
        Value::Tensor(t) => {
            let mut dims = t.shape.clone();
            // A trailing singleton dimension is harmless: a 3x1 column vector can
            // be written into a length-3 one-dimensional variable.
            while dims.len() > shape.len() {
                match dims.pop() {
                    Some(1) => {}
                    _ => {
                        return Err(nc_error(
                            builtin,
                            &ERR_ARGUMENT,
                            format!("{builtin}: data has more dimensions than the variable"),
                        ))
                    }
                }
            }
            while dims.len() < shape.len() {
                dims.push(1);
            }
            dims
        }
        _ => {
            let mut dims = vec![1usize; shape.len()];
            if let Some(last) = dims.last_mut() {
                *last = numbers.len().max(1);
            }
            dims
        }
    };
    let block: usize = data_shape.iter().product::<usize>().max(1);
    if block != numbers.len() {
        return Err(nc_error(
            builtin,
            &ERR_ARGUMENT,
            format!(
                "{builtin}: data shape {:?} does not match {} elements",
                data_shape,
                numbers.len()
            ),
        ));
    }
    let mut var_strides = vec![1usize; shape.len()];
    for dim in 1..shape.len() {
        var_strides[dim] = var_strides[dim - 1] * shape[dim - 1];
    }
    for (pos, value) in numbers.iter().enumerate() {
        let mut rem = pos;
        let mut linear = 0usize;
        for dim in 0..shape.len() {
            let len = data_shape[dim].max(1);
            let offset_in_dim = rem % len;
            rem /= len;
            let anchor = start
                .and_then(|v| v.get(dim).copied())
                .unwrap_or(1.0)
                .max(1.0) as usize
                - 1;
            let abs = anchor + offset_in_dim;
            if abs >= shape[dim] {
                return Err(nc_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!("{builtin}: data exceeds variable extent at the requested start"),
                ));
            }
            linear += abs * var_strides[dim];
        }
        file.vars[idx].numbers[linear] = *value;
    }
    Ok(())
}

#[runtime_builtin(
    name = "ncwrite",
    category = "io/netcdf",
    summary = "Write data into an existing NetCDF variable.",
    keywords = "ncwrite,netcdf,variable,file,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCWRITE_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn ncwrite_builtin(
    filename: Value,
    varname: Value,
    data: Value,
    rest: Vec<Value>,
) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCWRITE_NAME).await?;
    let varname = gather(&varname, NCWRITE_NAME).await?;
    let data = gather(&data, NCWRITE_NAME).await?;
    let rest = gather_args(NCWRITE_NAME, &rest).await?;
    let path = resolve_path(&filename, NCWRITE_NAME)?;
    let name = string_scalar(&varname, NCWRITE_NAME, "variable name")?;
    let bytes = read_file(&path, NCWRITE_NAME)?;

    if is_hdf5(&bytes) {
        return Err(nc_error(
            NCWRITE_NAME,
            &ERR_UNSUPPORTED,
            format!("{NCWRITE_NAME}: writing NetCDF-4 files is not supported"),
        ));
    }

    let mut file = parse_classic(NCWRITE_NAME, &bytes)?;
    let idx = file.var_index(&name).ok_or_else(|| {
        nc_error(
            NCWRITE_NAME,
            &ERR_ARGUMENT,
            format!("{NCWRITE_NAME}: variable '{name}' not found"),
        )
    })?;
    if file.vars.iter().any(|v| v.record) {
        return Err(nc_error(
            NCWRITE_NAME,
            &ERR_UNSUPPORTED,
            format!("{NCWRITE_NAME}: files with record (unlimited) variables cannot be rewritten"),
        ));
    }
    let start = rest.first().and_then(value_numbers);
    store_values_in_var(NCWRITE_NAME, &mut file, idx, &data, start.as_deref())?;
    let out = serialize_classic(NCWRITE_NAME, &file)?;
    write_file(&path, &out, NCWRITE_NAME)?;
    Ok(Value::OutputList(Vec::new()))
}

// ---------------------------------------------------------------- attributes

#[runtime_builtin(
    name = "ncreadatt",
    category = "io/netcdf",
    summary = "Read a NetCDF attribute.",
    keywords = "ncreadatt,netcdf,attribute,file,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCREDATT_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn ncreadatt_builtin(
    filename: Value,
    location: Value,
    attribute: Value,
) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCREDATT_NAME).await?;
    let location = gather(&location, NCREDATT_NAME).await?;
    let attribute = gather(&attribute, NCREDATT_NAME).await?;
    let path = resolve_path(&filename, NCREDATT_NAME)?;
    let location = string_scalar(&location, NCREDATT_NAME, "location")?;
    let attribute = string_scalar(&attribute, NCREDATT_NAME, "attribute name")?;
    let bytes = read_file(&path, NCREDATT_NAME)?;

    if is_hdf5(&bytes) {
        return nc4::read_attribute(NCREDATT_NAME, &path, &location, &attribute);
    }

    let file = parse_classic(NCREDATT_NAME, &bytes)?;
    let attrs = if location == "/" || location.is_empty() {
        &file.gatts
    } else {
        let idx = file.var_index(&location).ok_or_else(|| {
            nc_error(
                NCREDATT_NAME,
                &ERR_ARGUMENT,
                format!("{NCREDATT_NAME}: variable '{location}' not found"),
            )
        })?;
        &file.vars[idx].attrs
    };
    let found = attrs.iter().find(|a| a.name == attribute).ok_or_else(|| {
        nc_error(
            NCREDATT_NAME,
            &ERR_ARGUMENT,
            format!("{NCREDATT_NAME}: attribute '{attribute}' not found"),
        )
    })?;
    attr_value(&found.data, NCREDATT_NAME)
}

#[runtime_builtin(
    name = "ncwriteatt",
    category = "io/netcdf",
    summary = "Write a NetCDF attribute.",
    keywords = "ncwriteatt,netcdf,attribute,file,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCWRITEATT_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn ncwriteatt_builtin(
    filename: Value,
    location: Value,
    attribute: Value,
    value: Value,
) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCWRITEATT_NAME).await?;
    let location = gather(&location, NCWRITEATT_NAME).await?;
    let attribute = gather(&attribute, NCWRITEATT_NAME).await?;
    let value = gather(&value, NCWRITEATT_NAME).await?;
    let path = resolve_path(&filename, NCWRITEATT_NAME)?;
    let location = string_scalar(&location, NCWRITEATT_NAME, "location")?;
    let attribute = string_scalar(&attribute, NCWRITEATT_NAME, "attribute name")?;
    let bytes = read_file(&path, NCWRITEATT_NAME)?;

    if is_hdf5(&bytes) {
        return nc4::write_attribute(NCWRITEATT_NAME, &path, &location, &attribute, &value)
            .map(|()| Value::OutputList(Vec::new()));
    }

    let mut file = parse_classic(NCWRITEATT_NAME, &bytes)?;
    let new_attr = make_attr(NCWRITEATT_NAME, &attribute, &value)?;
    if location == "/" || location.is_empty() {
        upsert_attr(&mut file.gatts, new_attr);
    } else {
        let idx = file.var_index(&location).ok_or_else(|| {
            nc_error(
                NCWRITEATT_NAME,
                &ERR_ARGUMENT,
                format!("{NCWRITEATT_NAME}: variable '{location}' not found"),
            )
        })?;
        upsert_attr(&mut file.vars[idx].attrs, new_attr);
    }
    let out = serialize_classic(NCWRITEATT_NAME, &file)?;
    write_file(&path, &out, NCWRITEATT_NAME)?;
    Ok(Value::OutputList(Vec::new()))
}

fn upsert_attr(attrs: &mut Vec<NcAttr>, attr: NcAttr) {
    match attrs.iter().position(|a| a.name == attr.name) {
        Some(idx) => attrs[idx] = attr,
        None => attrs.push(attr),
    }
}

fn make_attr(builtin: &'static str, name: &str, value: &Value) -> BuiltinResult<NcAttr> {
    match value {
        Value::String(_) | Value::StringArray(_) | Value::CharArray(_) => {
            let text = match value {
                Value::CharArray(ca) => ca.data.iter().collect::<String>(),
                other => string_scalar(other, builtin, "attribute value")?,
            };
            Ok(NcAttr {
                name: name.to_string(),
                ty: NcType::Char,
                data: AttrData::Text(text),
            })
        }
        other => {
            let numbers = value_numbers(other).ok_or_else(|| {
                nc_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!("{builtin}: attribute value must be numeric or text"),
                )
            })?;
            let ty = match other {
                Value::Int(_) => NcType::Int,
                _ => NcType::Double,
            };
            Ok(NcAttr {
                name: name.to_string(),
                ty,
                data: AttrData::Numbers(numbers),
            })
        }
    }
}

// ---------------------------------------------------------------- ncdisp

#[runtime_builtin(
    name = "ncdisp",
    category = "io/netcdf",
    summary = "Format NetCDF metadata as text.",
    keywords = "ncdisp,netcdf,metadata,display",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCDISP_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn ncdisp_builtin(filename: Value, rest: Vec<Value>) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCDISP_NAME).await?;
    let rest = gather_args(NCDISP_NAME, &rest).await?;
    let path = resolve_path(&filename, NCDISP_NAME)?;
    let bytes = read_file(&path, NCDISP_NAME)?;

    if is_hdf5(&bytes) {
        let info = info_hdf5(NCDISP_NAME, &path, rest.first())?;
        return Ok(Value::String(render_info(&info)));
    }

    let file = parse_classic(NCDISP_NAME, &bytes)?;
    let mut text = String::new();
    text.push_str(&format!("Source:   {}\n", path.display()));
    text.push_str(&format!("Format:   classic{}\n", file.version));
    text.push_str("Dimensions:\n");
    for dim in &file.dims {
        text.push_str(&format!("   {} = {}\n", dim.name, dim.len));
    }
    if !file.gatts.is_empty() {
        text.push_str("Global Attributes:\n");
        for attr in &file.gatts {
            text.push_str(&format!(
                "   {} = {}\n",
                attr.name,
                render_attr_value(&attr.data)
            ));
        }
    }
    text.push_str("Variables:\n");
    for var in &file.vars {
        let shape = file.dim_shape(var);
        text.push_str(&format!("   {}\n", var.name));
        text.push_str(&format!("      Size:       {}\n", render_shape(&shape)));
        text.push_str(&format!("      Dimensions: {}\n", render_dim_names(&file, var)));
        text.push_str(&format!("      Datatype:   {}\n", var.ty.matlab_name()));
        for attr in &var.attrs {
            text.push_str(&format!(
                "      {} = {}\n",
                attr.name,
                render_attr_value(&attr.data)
            ));
        }
    }
    Ok(Value::String(text))
}

fn render_shape(shape: &[usize]) -> String {
    shape
        .iter()
        .map(|v| v.to_string())
        .collect::<Vec<_>>()
        .join("x")
}

fn render_dim_names(file: &NcFile, var: &NcVar) -> String {
    var.dims
        .iter()
        .map(|&dimid| {
            file.dims
                .get(dimid)
                .map(|d| d.name.clone())
                .unwrap_or_default()
        })
        .collect::<Vec<_>>()
        .join("   ")
}

fn render_attr_value(data: &AttrData) -> String {
    match data {
        AttrData::Text(text) => text.clone(),
        AttrData::Numbers(values) => values
            .iter()
            .map(|v| format!("{v}"))
            .collect::<Vec<_>>()
            .join("  "),
    }
}

fn render_info(value: &Value) -> String {
    match value {
        Value::Struct(st) => {
            let mut text = String::new();
            for (key, field) in &st.fields {
                text.push_str(&format!("{key}:\n"));
                text.push_str(&format!("   {}\n", render_field(field)));
            }
            text
        }
        other => format!("{other:?}\n"),
    }
}

fn render_field(value: &Value) -> String {
    match value {
        Value::Cell(cell) => {
            let mut out = String::new();
            for item in &cell.data {
                out.push_str(&format!("   {}\n", render_field(item)));
            }
            out
        }
        Value::Struct(st) => {
            let mut parts = Vec::new();
            for (key, field) in &st.fields {
                parts.push(format!("{key}={}", render_field(field)));
            }
            parts.join("  ")
        }
        Value::String(s) => s.clone(),
        Value::Num(n) => format!("{n}"),
        Value::Tensor(t) => render_shape(&t.shape),
        other => format!("{other:?}"),
    }
}

// ---------------------------------------------------------------- ncwriteschema

#[runtime_builtin(
    name = "ncwriteschema",
    category = "io/netcdf",
    summary = "Create the dimensions and variables described by an ncinfo schema.",
    keywords = "ncwriteschema,netcdf,schema,file,io",
    accel = "cpu",
    type_resolver(crate::builtins::io::netcdf::nc_type_resolver),
    descriptor(crate::builtins::io::netcdf::NCWRITESCHEMA_DESCRIPTOR),
    builtin_path = "crate::builtins::io::netcdf"
)]
async fn ncwriteschema_builtin(filename: Value, schema: Value) -> BuiltinResult<Value> {
    let filename = gather(&filename, NCWRITESCHEMA_NAME).await?;
    let schema = gather(&schema, NCWRITESCHEMA_NAME).await?;
    let path = resolve_path(&filename, NCWRITESCHEMA_NAME)?;
    let st = match &schema {
        Value::Struct(st) => st.clone(),
        _ => {
            return Err(nc_error(
                NCWRITESCHEMA_NAME,
                &ERR_ARGUMENT,
                format!("{NCWRITESCHEMA_NAME}: schema must be a structure returned by ncinfo"),
            ))
        }
    };

    let mut dims: Vec<(String, usize)> = Vec::new();
    if let Some(Value::Cell(cell)) = st.fields.get("Dimensions") {
        for entry in &cell.data {
            if let Value::Struct(d) = entry {
                let name = d
                    .fields
                    .get("Name")
                    .map(|v| string_scalar(v, NCWRITESCHEMA_NAME, "dimension name"))
                    .transpose()?
                    .unwrap_or_default();
                let len = d
                    .fields
                    .get("Length")
                    .and_then(value_numbers)
                    .and_then(|v| v.first().copied())
                    .unwrap_or(1.0);
                dims.push((name, len as usize));
            }
        }
    }

    let mut variables: Vec<(String, NcType, Vec<(String, usize)>)> = Vec::new();
    if let Some(Value::Cell(cell)) = st.fields.get("Variables") {
        for entry in &cell.data {
            if let Value::Struct(v) = entry {
                let name = v
                    .fields
                    .get("Name")
                    .map(|value| string_scalar(value, NCWRITESCHEMA_NAME, "variable name"))
                    .transpose()?
                    .unwrap_or_default();
                let ty = v
                    .fields
                    .get("Datatype")
                    .map(|value| string_scalar(value, NCWRITESCHEMA_NAME, "Datatype"))
                    .transpose()?
                    .and_then(|text| NcType::from_matlab_name(&text))
                    .unwrap_or(NcType::Double);
                let mut var_dims = Vec::new();
                if let Some(Value::Cell(names)) = v.fields.get("Dimensions") {
                    for dim in &names.data {
                        let dim_name = string_scalar(dim, NCWRITESCHEMA_NAME, "dimension name")?;
                        let len = dims
                            .iter()
                            .find(|(n, _)| n == &dim_name)
                            .map(|(_, l)| *l)
                            .unwrap_or(1);
                        var_dims.push((dim_name, len));
                    }
                }
                variables.push((name, ty, var_dims));
            }
        }
    }

    if path.exists() {
        fs::remove_file(&path).map_err(|err| {
            nc_error(
                NCWRITESCHEMA_NAME,
                &ERR_IO,
                format!("{NCWRITESCHEMA_NAME}: unable to replace '{}': {err}", path.display()),
            )
        })?;
    }

    for (name, ty, var_dims) in variables {
        let mut rest = Vec::new();
        let mut entries = Vec::new();
        for (dim_name, len) in &var_dims {
            entries.push(Value::String(dim_name.clone()));
            entries.push(Value::Num(*len as f64));
        }
        rest.push(Value::String("Dimensions".to_string()));
        rest.push(crate::make_cell(entries, 1, var_dims.len() * 2).map_err(|msg| {
            nc_error(NCWRITESCHEMA_NAME, &ERR_ARGUMENT, msg)
        })?);
        rest.push(Value::String("Datatype".to_string()));
        rest.push(Value::String(ty.matlab_name().to_string()));
        create_variable(NCWRITESCHEMA_NAME, &path, &name, &rest)?;
    }
    Ok(Value::OutputList(Vec::new()))
}
