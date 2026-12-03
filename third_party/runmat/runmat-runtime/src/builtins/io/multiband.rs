//! MATLAB-compatible multiband binary image I/O builtins.
//!
//! `multibandwrite` stores a band-sequential / band-interleaved-by-line /
//! band-interleaved-by-pixel raw binary file; `multibandread` reads that layout
//! back into a 3-D double array.  The write path infers the precision from the
//! input class, matching MATLAB's default.  Documented gaps: bit-packed
//! precisions, the name-value write options, and non-IEEE byte orders.

use runmat_filesystem as fs;
use std::path::{Path, PathBuf};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor, Type,
};
use runmat_macros::runtime_builtin;
use runmat_value::{IntegerStorage, NumericDType, Tensor, Value};

use crate::builtins::common::fs::expand_user_path;
use crate::{build_runtime_error, gather_if_needed_async, BuiltinResult, RuntimeError};

const MULTIBANDWRITE_NAME: &str = "multibandwrite";
const MULTIBANDREAD_NAME: &str = "multibandread";

const OUT_DATA: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "X",
    ty: BuiltinParamType::NumericArray,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "3-D array of band data.",
}];
const OUT_NONE: [BuiltinParamDescriptor; 0] = [];

const IN_WRITE: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "data",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "M-by-N-by-P band data.",
    },
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Destination file name.",
    },
    BuiltinParamDescriptor {
        name: "interleave",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "'bsq', 'bil', or 'bip'.",
    },
];
const IN_READ: [BuiltinParamDescriptor; 6] = [
    BuiltinParamDescriptor {
        name: "filename",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Source file name.",
    },
    BuiltinParamDescriptor {
        name: "size",
        ty: BuiltinParamType::NumericArray,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "[rows cols bands].",
    },
    BuiltinParamDescriptor {
        name: "precision",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Storage precision such as 'double' or 'uint8'.",
    },
    BuiltinParamDescriptor {
        name: "offset",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Header bytes to skip.",
    },
    BuiltinParamDescriptor {
        name: "interleave",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "'bsq', 'bil', or 'bip'.",
    },
    BuiltinParamDescriptor {
        name: "byteorder",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "'ieee-le' or 'ieee-be'.",
    },
];

const MULTIBANDWRITE_SIGNATURES: [BuiltinSignatureDescriptor; 1] =
    [BuiltinSignatureDescriptor {
        label: "multibandwrite(data, filename, interleave)",
        inputs: &IN_WRITE,
        outputs: &OUT_NONE,
    }];
const MULTIBANDREAD_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "X = multibandread(filename, size, precision, offset, interleave, byteorder)",
    inputs: &IN_READ,
    outputs: &OUT_DATA,
}];

const ERR_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.MULTIBAND.ARGUMENT",
    identifier: Some("RunMat:multiband:InvalidArgument"),
    when: "The band data, size vector, precision, interleave, or byte order is malformed.",
    message: "multiband: invalid argument",
};
const ERR_IO: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.MULTIBAND.IO",
    identifier: Some("RunMat:multiband:Io"),
    when: "The band file cannot be opened, read, or written.",
    message: "multiband: file I/O failed",
};
const ERRORS: [BuiltinErrorDescriptor; 2] = [ERR_ARGUMENT, ERR_IO];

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

descriptor!(MULTIBANDWRITE_DESCRIPTOR, MULTIBANDWRITE_SIGNATURES);
descriptor!(MULTIBANDREAD_DESCRIPTOR, MULTIBANDREAD_SIGNATURES);

fn band_error(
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

fn multiband_type_resolver(
    _args: &[runmat_builtins::Type],
    _ctx: &runmat_builtins::ResolveContext,
) -> Type {
    Type::Unknown
}

async fn gather(value: &Value, builtin: &'static str) -> BuiltinResult<Value> {
    gather_if_needed_async(value).await.map_err(|err| {
        let identifier = err.identifier().map(|value| value.to_string());
        let message = err.message().to_string();
        let mut builder = build_runtime_error(message)
            .with_builtin(builtin)
            .with_source(err);
        if let Some(identifier) = identifier {
            builder = builder.with_identifier(identifier);
        }
        builder.build()
    })
}

fn string_scalar(value: &Value, builtin: &'static str, label: &str) -> BuiltinResult<String> {
    match value {
        Value::String(s) => Ok(s.clone()),
        Value::CharArray(ca) if ca.rows == 1 => Ok(ca.data.iter().collect()),
        Value::StringArray(sa) if sa.data.len() == 1 => Ok(sa.data[0].clone()),
        _ => Err(band_error(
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
        return Err(band_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: filename must not be empty"),
        ));
    }
    let expanded = expand_user_path(trimmed, builtin)
        .map_err(|msg| band_error(builtin, &ERR_ARGUMENT, msg))?;
    Ok(Path::new(&expanded).to_path_buf())
}

fn scalar_number(value: &Value) -> Option<f64> {
    match value {
        Value::Num(n) => Some(*n),
        Value::Bool(b) => Some(if *b { 1.0 } else { 0.0 }),
        Value::Int(v) => Some(v.to_f64()),
        Value::Tensor(t) if t.len() == 1 => t.materialize_f64().first().copied(),
        _ => None,
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Interleave {
    Bsq,
    Bil,
    Bip,
}

fn parse_interleave(value: &str, builtin: &'static str) -> BuiltinResult<Interleave> {
    match value.trim().to_ascii_lowercase().as_str() {
        "bsq" => Ok(Interleave::Bsq),
        "bil" => Ok(Interleave::Bil),
        "bip" => Ok(Interleave::Bip),
        _ => Err(band_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: interleave must be 'bsq', 'bil', or 'bip'"),
        )),
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum ByteOrder {
    Little,
    Big,
}

fn parse_byteorder(value: &str, builtin: &'static str) -> BuiltinResult<ByteOrder> {
    let lower = value.trim().to_ascii_lowercase();
    if lower.starts_with("ieee-le") {
        Ok(ByteOrder::Little)
    } else if lower.starts_with("ieee-be") {
        Ok(ByteOrder::Big)
    } else {
        Err(band_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: byte order must be 'ieee-le' or 'ieee-be'"),
        ))
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Precision {
    U8,
    I8,
    U16,
    I16,
    U32,
    I32,
    U64,
    I64,
    F32,
    F64,
}

impl Precision {
    fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_lowercase().as_str() {
            "uint8" => Some(Precision::U8),
            "int8" => Some(Precision::I8),
            "uint16" => Some(Precision::U16),
            "int16" => Some(Precision::I16),
            "uint32" => Some(Precision::U32),
            "int32" => Some(Precision::I32),
            "uint64" => Some(Precision::U64),
            "int64" => Some(Precision::I64),
            "single" | "float32" => Some(Precision::F32),
            "double" | "float64" => Some(Precision::F64),
            _ => None,
        }
    }

    fn size(self) -> usize {
        match self {
            Precision::U8 | Precision::I8 => 1,
            Precision::U16 | Precision::I16 => 2,
            Precision::U32 | Precision::I32 | Precision::F32 => 4,
            Precision::U64 | Precision::I64 | Precision::F64 => 8,
        }
    }

    fn encode(self, value: f64, out: &mut Vec<u8>) {
        let rounded = if value.is_nan() { 0.0 } else { value.round() };
        match self {
            Precision::U8 => out.push(rounded.clamp(0.0, 255.0) as u8),
            Precision::I8 => out.push(rounded.clamp(-128.0, 127.0) as i8 as u8),
            Precision::U16 => out.extend_from_slice(&(rounded.clamp(0.0, 65535.0) as u16).to_le_bytes()),
            Precision::I16 => out.extend_from_slice(
                &(rounded.clamp(-32768.0, 32767.0) as i16).to_le_bytes(),
            ),
            Precision::U32 => out.extend_from_slice(
                &(rounded.clamp(0.0, u32::MAX as f64) as u32).to_le_bytes(),
            ),
            Precision::I32 => out.extend_from_slice(
                &(rounded.clamp(i32::MIN as f64, i32::MAX as f64) as i32).to_le_bytes(),
            ),
            Precision::U64 => out.extend_from_slice(
                &(rounded.clamp(0.0, u64::MAX as f64) as u64).to_le_bytes(),
            ),
            Precision::I64 => out.extend_from_slice(
                &(rounded.clamp(i64::MIN as f64, i64::MAX as f64) as i64).to_le_bytes(),
            ),
            Precision::F32 => out.extend_from_slice(&(value as f32).to_le_bytes()),
            Precision::F64 => out.extend_from_slice(&value.to_le_bytes()),
        }
    }

    fn decode(self, bytes: &[u8], order: ByteOrder) -> f64 {
        macro_rules! read {
            ($ty:ty, $n:expr) => {{
                let mut buf = [0u8; $n];
                buf.copy_from_slice(&bytes[..$n]);
                match order {
                    ByteOrder::Little => <$ty>::from_le_bytes(buf),
                    ByteOrder::Big => <$ty>::from_be_bytes(buf),
                }
            }};
        }
        match self {
            Precision::U8 => bytes[0] as f64,
            Precision::I8 => bytes[0] as i8 as f64,
            Precision::U16 => read!(u16, 2) as f64,
            Precision::I16 => read!(i16, 2) as f64,
            Precision::U32 => read!(u32, 4) as f64,
            Precision::I32 => read!(i32, 4) as f64,
            Precision::U64 => read!(u64, 8) as f64,
            Precision::I64 => read!(i64, 8) as f64,
            Precision::F32 => f32::from_bits(read!(u32, 4)) as f64,
            Precision::F64 => f64::from_bits(read!(u64, 8)),
        }
    }
}

struct BandData {
    values: Vec<f64>,
    rows: usize,
    cols: usize,
    bands: usize,
    precision: Precision,
}

fn tensor_precision(tensor: &Tensor) -> Precision {
    if let Some(storage) = tensor.integer_storage() {
        return match storage {
            IntegerStorage::U8(_) => Precision::U8,
            IntegerStorage::I8(_) => Precision::I8,
            IntegerStorage::U16(_) => Precision::U16,
            IntegerStorage::I16(_) => Precision::I16,
            IntegerStorage::U32(_) => Precision::U32,
            IntegerStorage::I32(_) => Precision::I32,
            IntegerStorage::U64(_) => Precision::U64,
            IntegerStorage::I64(_) => Precision::I64,
        };
    }
    match tensor.numeric_dtype() {
        NumericDType::F32 => Precision::F32,
        _ => Precision::F64,
    }
}

fn extract_bands(value: &Value, builtin: &'static str) -> BuiltinResult<BandData> {
    let (values, shape, precision) = match value {
        Value::Num(n) => (vec![*n], vec![1usize, 1, 1], Precision::F64),
        Value::Bool(b) => (
            vec![if *b { 1.0 } else { 0.0 }],
            vec![1usize, 1, 1],
            Precision::F64,
        ),
        Value::Int(v) => (vec![v.to_f64()], vec![1usize, 1, 1], Precision::F64),
        Value::Tensor(t) => {
            if t.shape.len() > 3 {
                return Err(band_error(
                    builtin,
                    &ERR_ARGUMENT,
                    format!("{builtin}: data must have at most three dimensions"),
                ));
            }
            let mut dims = t.shape.clone();
            while dims.len() < 3 {
                dims.push(1);
            }
            (t.materialize_f64(), dims, tensor_precision(t))
        }
        _ => {
            return Err(band_error(
                builtin,
                &ERR_ARGUMENT,
                format!("{builtin}: data must be a real numeric array"),
            ))
        }
    };
    let rows = shape[0];
    let cols = shape[1];
    let bands = shape[2];
    if rows == 0 || cols == 0 || bands == 0 {
        return Err(band_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: data must not be empty"),
        ));
    }
    if values.len() != rows * cols * bands {
        return Err(band_error(
            builtin,
            &ERR_ARGUMENT,
            format!("{builtin}: data dimensions are inconsistent"),
        ));
    }
    Ok(BandData {
        values,
        rows,
        cols,
        bands,
        precision,
    })
}

fn band_index(row: usize, col: usize, band: usize, rows: usize, cols: usize) -> usize {
    row + col * rows + band * rows * cols
}

#[runtime_builtin(
    name = "multibandwrite",
    category = "images/multiband",
    summary = "Write band data to a raw binary file.",
    keywords = "multibandwrite,bsq,bil,bip,binary,bands,image",
    accel = "cpu",
    type_resolver(crate::builtins::io::multiband::multiband_type_resolver),
    descriptor(crate::builtins::io::multiband::MULTIBANDWRITE_DESCRIPTOR),
    builtin_path = "crate::builtins::io::multiband"
)]
async fn multibandwrite_builtin(
    data: Value,
    filename: Value,
    interleave: Value,
) -> BuiltinResult<Value> {
    let data = gather(&data, MULTIBANDWRITE_NAME).await?;
    let filename = gather(&filename, MULTIBANDWRITE_NAME).await?;
    let interleave = gather(&interleave, MULTIBANDWRITE_NAME).await?;
    let path = resolve_path(&filename, MULTIBANDWRITE_NAME)?;
    let layout = parse_interleave(
        &string_scalar(&interleave, MULTIBANDWRITE_NAME, "interleave")?,
        MULTIBANDWRITE_NAME,
    )?;
    let bands = extract_bands(&data, MULTIBANDWRITE_NAME)?;
    let rows = bands.rows;
    let cols = bands.cols;
    let count = rows * cols * bands.bands;
    let mut bytes = Vec::with_capacity(count * bands.precision.size());
    write_band_order(&mut bytes, &bands, layout, rows, cols);
    fs::write_async(&path, &bytes).await.map_err(|err| {
        band_error(
            MULTIBANDWRITE_NAME,
            &ERR_IO,
            format!(
                "{MULTIBANDWRITE_NAME}: unable to write \"{}\" ({err})",
                path.display()
            ),
        )
    })?;
    Ok(Value::OutputList(Vec::new()))
}

fn write_band_order(
    out: &mut Vec<u8>,
    bands: &BandData,
    layout: Interleave,
    rows: usize,
    cols: usize,
) {
    match layout {
        Interleave::Bsq => {
            for band in 0..bands.bands {
                for row in 0..rows {
                    for col in 0..cols {
                        let index = band_index(row, col, band, rows, cols);
                        bands.precision.encode(bands.values[index], out);
                    }
                }
            }
        }
        Interleave::Bil => {
            for row in 0..rows {
                for band in 0..bands.bands {
                    for col in 0..cols {
                        let index = band_index(row, col, band, rows, cols);
                        bands.precision.encode(bands.values[index], out);
                    }
                }
            }
        }
        Interleave::Bip => {
            for row in 0..rows {
                for col in 0..cols {
                    for band in 0..bands.bands {
                        let index = band_index(row, col, band, rows, cols);
                        bands.precision.encode(bands.values[index], out);
                    }
                }
            }
        }
    }
}

#[runtime_builtin(
    name = "multibandread",
    category = "images/multiband",
    summary = "Read a raw multiband binary file.",
    keywords = "multibandread,bsq,bil,bip,binary,bands,image",
    accel = "cpu",
    type_resolver(crate::builtins::io::multiband::multiband_type_resolver),
    descriptor(crate::builtins::io::multiband::MULTIBANDREAD_DESCRIPTOR),
    builtin_path = "crate::builtins::io::multiband"
)]
async fn multibandread_builtin(
    filename: Value,
    size: Value,
    precision: Value,
    offset: Value,
    interleave: Value,
    byteorder: Value,
) -> BuiltinResult<Value> {
    let filename = gather(&filename, MULTIBANDREAD_NAME).await?;
    let size = gather(&size, MULTIBANDREAD_NAME).await?;
    let precision = gather(&precision, MULTIBANDREAD_NAME).await?;
    let offset = gather(&offset, MULTIBANDREAD_NAME).await?;
    let interleave = gather(&interleave, MULTIBANDREAD_NAME).await?;
    let byteorder = gather(&byteorder, MULTIBANDREAD_NAME).await?;
    let path = resolve_path(&filename, MULTIBANDREAD_NAME)?;
    let dims = parse_size(&size)?;
    let precision_text = string_scalar(&precision, MULTIBANDREAD_NAME, "precision")?;
    let precision = Precision::parse(&precision_text).ok_or_else(|| {
        band_error(
            MULTIBANDREAD_NAME,
            &ERR_ARGUMENT,
            format!("{MULTIBANDREAD_NAME}: unrecognized precision '{precision_text}'"),
        )
    })?;
    let offset_value = scalar_number(&offset).ok_or_else(|| {
        band_error(
            MULTIBANDREAD_NAME,
            &ERR_ARGUMENT,
            format!("{MULTIBANDREAD_NAME}: offset must be a numeric scalar"),
        )
    })?;
    if !offset_value.is_finite() || offset_value < 0.0 || offset_value.fract() != 0.0 {
        return Err(band_error(
            MULTIBANDREAD_NAME,
            &ERR_ARGUMENT,
            format!("{MULTIBANDREAD_NAME}: offset must be a nonnegative integer"),
        ));
    }
    let offset = offset_value as usize;
    let layout = parse_interleave(
        &string_scalar(&interleave, MULTIBANDREAD_NAME, "interleave")?,
        MULTIBANDREAD_NAME,
    )?;
    let order = parse_byteorder(
        &string_scalar(&byteorder, MULTIBANDREAD_NAME, "byte order")?,
        MULTIBANDREAD_NAME,
    )?;
    let bytes = fs::read_async(&path).await.map_err(|err| {
        band_error(
            MULTIBANDREAD_NAME,
            &ERR_IO,
            format!(
                "{MULTIBANDREAD_NAME}: unable to read \"{}\" ({err})",
                path.display()
            ),
        )
    })?;
    let rows = dims[0];
    let cols = dims[1];
    let bands = dims[2];
    let count = rows
        .checked_mul(cols)
        .and_then(|value| value.checked_mul(bands))
        .ok_or_else(|| {
            band_error(
                MULTIBANDREAD_NAME,
                &ERR_ARGUMENT,
                format!("{MULTIBANDREAD_NAME}: size vector overflows platform limits"),
            )
        })?;
    let sample_bytes = precision.size();
    let required = offset
        .checked_add(count.saturating_mul(sample_bytes))
        .ok_or_else(|| {
            band_error(
                MULTIBANDREAD_NAME,
                &ERR_IO,
                format!("{MULTIBANDREAD_NAME}: requested data exceeds the file size"),
            )
        })?;
    if required > bytes.len() {
        return Err(band_error(
            MULTIBANDREAD_NAME,
            &ERR_IO,
            format!("{MULTIBANDREAD_NAME}: requested data exceeds the file size"),
        ));
    }
    let mut values = vec![0.0f64; count];
    let mut cursor = offset;
    read_band_order(
        &bytes, &mut cursor, &mut values, layout, rows, cols, bands, precision, order,
    )?;
    let shape = if bands == 1 {
        vec![rows, cols]
    } else {
        vec![rows, cols, bands]
    };
    Tensor::new(values, shape)
        .map(Value::Tensor)
        .map_err(|message| band_error(MULTIBANDREAD_NAME, &ERR_IO, message))
}

fn parse_size(value: &Value) -> BuiltinResult<[usize; 3]> {
    let raw = match value {
        Value::Tensor(t) => t.materialize_f64(),
        Value::Num(n) => vec![*n],
        _ => {
            return Err(band_error(
                MULTIBANDREAD_NAME,
                &ERR_ARGUMENT,
                format!("{MULTIBANDREAD_NAME}: size must be a numeric vector"),
            ))
        }
    };
    if raw.len() < 2 || raw.len() > 3 {
        return Err(band_error(
            MULTIBANDREAD_NAME,
            &ERR_ARGUMENT,
            format!("{MULTIBANDREAD_NAME}: size must be [rows cols] or [rows cols bands]"),
        ));
    }
    let mut dims = [1usize; 3];
    for (index, entry) in raw.iter().enumerate() {
        if !entry.is_finite() || *entry < 1.0 || entry.fract() != 0.0 {
            return Err(band_error(
                MULTIBANDREAD_NAME,
                &ERR_ARGUMENT,
                format!("{MULTIBANDREAD_NAME}: size entries must be positive integers"),
            ));
        }
        dims[index] = *entry as usize;
    }
    Ok(dims)
}

#[allow(clippy::too_many_arguments)]
fn read_band_order(
    bytes: &[u8],
    cursor: &mut usize,
    values: &mut [f64],
    layout: Interleave,
    rows: usize,
    cols: usize,
    bands: usize,
    precision: Precision,
    order: ByteOrder,
) -> BuiltinResult<()> {
    let sample_bytes = precision.size();
    let next = |values: &mut [f64], index: usize, cursor: &mut usize| {
        let sample = &bytes[*cursor..*cursor + sample_bytes];
        *cursor += sample_bytes;
        values[index] = precision.decode(sample, order);
    };
    match layout {
        Interleave::Bsq => {
            for band in 0..bands {
                for row in 0..rows {
                    for col in 0..cols {
                        let index = band_index(row, col, band, rows, cols);
                        next(values, index, cursor);
                    }
                }
            }
        }
        Interleave::Bil => {
            for row in 0..rows {
                for band in 0..bands {
                    for col in 0..cols {
                        let index = band_index(row, col, band, rows, cols);
                        next(values, index, cursor);
                    }
                }
            }
        }
        Interleave::Bip => {
            for row in 0..rows {
                for col in 0..cols {
                    for band in 0..bands {
                        let index = band_index(row, col, band, rows, cols);
                        next(values, index, cursor);
                    }
                }
            }
        }
    }
    Ok(())
}
