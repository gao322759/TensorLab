//! MATLAB-compatible `fscanf` builtin.
//!
//! Reads formatted data from a file handle created by `fopen`. Supported
//! conversions: `%d`/`%i`/`%u` (integers), `%f`/`%e`/`%g` (floating point),
//! `%s` (whitespace-delimited token) and `%c` (fixed width characters).
//! `sizeA` accepts an element count, `[m n]`, or `[m Inf]`.
//!
//! Documented gaps: hexadecimal/octal `%i` prefixes, field widths for numeric
//! conversions, `%[` scansets, and mixing numeric with character conversions
//! in one format string.

use std::io::{Read, Seek, SeekFrom};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor, Type,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, Tensor, Value};

use crate::builtins::io::filetext::helpers::extract_scalar_string;
use crate::builtins::io::filetext::registry;
use crate::{build_runtime_error, gather_if_needed_async, BuiltinResult, RuntimeError};

const BUILTIN_NAME: &str = "fscanf";
const ERROR_BAD_FID: &str = "invalid file identifier. Use fopen to generate a valid file ID.";

const OUT_DATA: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "A",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Parsed values (numeric column vector or character row).",
}];
const OUT_COUNT: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "A",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Parsed values (numeric column vector or character row).",
    },
    BuiltinParamDescriptor {
        name: "count",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Optional,
        default: None,
        description: "Number of values read.",
    },
];

const FSCANF_INPUTS: [BuiltinParamDescriptor; 2] = [
    BuiltinParamDescriptor {
        name: "fid",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "File identifier opened by fopen.",
    },
    BuiltinParamDescriptor {
        name: "format",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Conversion specification, for example '%d' or '%f'.",
    },
];
const FSCANF_INPUTS_SIZE: [BuiltinParamDescriptor; 3] = [
    BuiltinParamDescriptor {
        name: "fid",
        ty: BuiltinParamType::NumericScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "File identifier opened by fopen.",
    },
    BuiltinParamDescriptor {
        name: "format",
        ty: BuiltinParamType::StringScalar,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Conversion specification, for example '%d' or '%f'.",
    },
    BuiltinParamDescriptor {
        name: "sizeA",
        ty: BuiltinParamType::Any,
        arity: BuiltinParamArity::Required,
        default: None,
        description: "Element count, [m n], or [m Inf].",
    },
];

const FSCANF_SIGNATURES: [BuiltinSignatureDescriptor; 2] = [
    BuiltinSignatureDescriptor {
        label: "A = fscanf(fid, format)",
        inputs: &FSCANF_INPUTS,
        outputs: &OUT_DATA,
    },
    BuiltinSignatureDescriptor {
        label: "[A, count] = fscanf(fid, format, sizeA)",
        inputs: &FSCANF_INPUTS_SIZE,
        outputs: &OUT_COUNT,
    },
];

const FSCANF_ERROR: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.FSCANF.ERROR",
    identifier: Some("RunMat:fscanf:InvalidArgument"),
    when: "The identifier, format, or size argument is malformed or the handle is closed.",
    message: "fscanf: invalid argument",
};
const FSCANF_ERRORS: [BuiltinErrorDescriptor; 1] = [FSCANF_ERROR];

pub const FSCANF_DESCRIPTOR: BuiltinDescriptor = BuiltinDescriptor {
    signatures: &FSCANF_SIGNATURES,
    output_mode: BuiltinOutputMode::ByRequestedOutputCount,
    completion_policy: BuiltinCompletionPolicy::Public,
    errors: &FSCANF_ERRORS,
};

fn fscanf_error(message: impl Into<String>) -> RuntimeError {
    build_runtime_error(message)
        .with_builtin(BUILTIN_NAME)
        .with_identifier("RunMat:fscanf:InvalidArgument")
        .build()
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

pub(crate) fn fscanf_type_resolver(
    _args: &[runmat_builtins::Type],
    _ctx: &runmat_builtins::ResolveContext,
) -> Type {
    Type::Unknown
}

fn parse_fid(value: &Value) -> BuiltinResult<i32> {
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
            return Err(fscanf_error(
                "fscanf: file identifier must be a numeric scalar",
            ))
        }
    };
    if !raw.is_finite() || raw.fract() != 0.0 {
        return Err(fscanf_error("fscanf: file identifier must be an integer"));
    }
    Ok(raw as i32)
}

#[derive(Clone, Copy)]
enum Conversion {
    Integer,
    Float,
    Token,
    Chars(usize),
}

enum FormatToken {
    Literal(u8),
    Whitespace,
    Convert(Conversion),
}

fn parse_format(format: &str) -> Vec<FormatToken> {
    let bytes = format.as_bytes();
    let mut tokens = Vec::new();
    let mut index = 0;
    while index < bytes.len() {
        let byte = bytes[index];
        if byte == b'%' {
            index += 1;
            let mut width = 0usize;
            let mut has_width = false;
            while index < bytes.len() && bytes[index].is_ascii_digit() {
                width = width * 10 + (bytes[index] - b'0') as usize;
                has_width = true;
                index += 1;
            }
            if index >= bytes.len() {
                tokens.push(FormatToken::Literal(b'%'));
                break;
            }
            let conversion = match bytes[index] {
                b'd' | b'i' | b'u' => Conversion::Integer,
                b'f' | b'F' | b'e' | b'E' | b'g' | b'G' => Conversion::Float,
                b's' => Conversion::Token,
                b'c' => Conversion::Chars(if has_width { width.max(1) } else { 1 }),
                b'%' => {
                    index += 1;
                    tokens.push(FormatToken::Literal(b'%'));
                    continue;
                }
                _ => {
                    index += 1;
                    tokens.push(FormatToken::Literal(bytes[index - 1]));
                    continue;
                }
            };
            index += 1;
            tokens.push(FormatToken::Convert(conversion));
        } else if byte.is_ascii_whitespace() {
            if !matches!(tokens.last(), Some(FormatToken::Whitespace)) {
                tokens.push(FormatToken::Whitespace);
            }
            index += 1;
        } else {
            tokens.push(FormatToken::Literal(byte));
            index += 1;
        }
    }
    tokens
}

struct Scanner<'a> {
    data: &'a [u8],
    pos: usize,
}

impl<'a> Scanner<'a> {
    fn new(data: &'a [u8]) -> Self {
        Self { data, pos: 0 }
    }

    fn skip_whitespace(&mut self) {
        while self.pos < self.data.len() && self.data[self.pos].is_ascii_whitespace() {
            self.pos += 1;
        }
    }

    fn read_number(&mut self, integer: bool) -> Option<f64> {
        self.skip_whitespace();
        let start = self.pos;
        if self.pos < self.data.len() && (self.data[self.pos] == b'+' || self.data[self.pos] == b'-') {
            self.pos += 1;
        }
        let digits_start = self.pos;
        while self.pos < self.data.len() && self.data[self.pos].is_ascii_digit() {
            self.pos += 1;
        }
        if self.pos == digits_start {
            self.pos = start;
            return None;
        }
        if !integer {
            if self.pos < self.data.len() && self.data[self.pos] == b'.' {
                self.pos += 1;
                while self.pos < self.data.len() && self.data[self.pos].is_ascii_digit() {
                    self.pos += 1;
                }
            }
            if self.pos < self.data.len() && (self.data[self.pos] == b'e' || self.data[self.pos] == b'E') {
                let exponent_start = self.pos;
                self.pos += 1;
                if self.pos < self.data.len() && (self.data[self.pos] == b'+' || self.data[self.pos] == b'-') {
                    self.pos += 1;
                }
                let exponent_digits = self.pos;
                while self.pos < self.data.len() && self.data[self.pos].is_ascii_digit() {
                    self.pos += 1;
                }
                if self.pos == exponent_digits {
                    self.pos = exponent_start;
                }
            }
        }
        let text = std::str::from_utf8(&self.data[start..self.pos]).ok()?;
        match text.parse::<f64>() {
            Ok(value) => Some(value),
            Err(_) => {
                self.pos = start;
                None
            }
        }
    }

    fn read_token(&mut self) -> Option<Vec<u8>> {
        self.skip_whitespace();
        let start = self.pos;
        while self.pos < self.data.len() && !self.data[self.pos].is_ascii_whitespace() {
            self.pos += 1;
        }
        if self.pos == start {
            None
        } else {
            Some(self.data[start..self.pos].to_vec())
        }
    }

    fn read_chars(&mut self, width: usize) -> Option<Vec<u8>> {
        if self.pos >= self.data.len() {
            return None;
        }
        let end = (self.pos + width).min(self.data.len());
        let slice = self.data[self.pos..end].to_vec();
        self.pos = end;
        Some(slice)
    }
}

enum ScanResult {
    Numeric(Vec<f64>),
    Text(Vec<u8>),
}

fn scan(tokens: &[FormatToken], input: &[u8], limit: usize) -> (ScanResult, usize, usize) {
    let mut scanner = Scanner::new(input);
    let mut numeric = Vec::new();
    let mut text = Vec::new();
    let mut has_numeric = false;
    let mut has_text = false;
    let mut count = 0usize;
    loop {
        let mut progressed = false;
        for token in tokens {
            if numeric.len() + text.len() >= limit {
                break;
            }
            let ok = match token {
                FormatToken::Whitespace => {
                    scanner.skip_whitespace();
                    true
                }
                FormatToken::Literal(byte) => {
                    if scanner.pos < scanner.data.len() && scanner.data[scanner.pos] == *byte {
                        scanner.pos += 1;
                        true
                    } else {
                        false
                    }
                }
                FormatToken::Convert(Conversion::Integer) => match scanner.read_number(true) {
                    Some(value) => {
                        numeric.push(value);
                        has_numeric = true;
                        count += 1;
                        true
                    }
                    None => false,
                },
                FormatToken::Convert(Conversion::Float) => match scanner.read_number(false) {
                    Some(value) => {
                        numeric.push(value);
                        has_numeric = true;
                        count += 1;
                        true
                    }
                    None => false,
                },
                FormatToken::Convert(Conversion::Token) => match scanner.read_token() {
                    Some(bytes) => {
                        count += bytes.len();
                        text.extend_from_slice(&bytes);
                        has_text = true;
                        true
                    }
                    None => false,
                },
                FormatToken::Convert(Conversion::Chars(width)) => match scanner.read_chars(*width) {
                    Some(bytes) => {
                        count += bytes.len();
                        text.extend_from_slice(&bytes);
                        has_text = true;
                        true
                    }
                    None => false,
                },
            };
            if !ok {
                let result = if has_text && !has_numeric {
                    ScanResult::Text(text.clone())
                } else {
                    ScanResult::Numeric(numeric.clone())
                };
                return (result, scanner.pos, count);
            }
            progressed = true;
        }
        if !progressed {
            break;
        }
        if numeric.len() + text.len() >= limit {
            break;
        }
        if scanner.pos >= input.len() {
            break;
        }
    }
    let result = if has_text && !has_numeric {
        ScanResult::Text(text)
    } else {
        ScanResult::Numeric(numeric)
    };
    (result, scanner.pos, count)
}

#[derive(Clone, Copy)]
enum SizeSpec {
    All,
    Count(usize),
    Matrix { rows: usize, cols: Option<usize> },
}

fn parse_size(value: &Value) -> BuiltinResult<SizeSpec> {
    let numbers: Vec<f64> = match value {
        Value::Num(n) => vec![*n],
        Value::Int(int) => vec![int.to_f64()],
        Value::Tensor(t) => t.materialize_f64(),
        Value::LogicalArray(a) => a.data.iter().map(|v| if *v != 0 { 1.0 } else { 0.0 }).collect(),
        _ => return Err(fscanf_error("fscanf: sizeA must be numeric")),
    };
    if numbers.is_empty() {
        return Err(fscanf_error("fscanf: sizeA must not be empty"));
    }
    if numbers.len() == 1 {
        let raw = numbers[0];
        if raw.is_infinite() && raw > 0.0 {
            return Ok(SizeSpec::All);
        }
        if !raw.is_finite() || raw < 0.0 {
            return Err(fscanf_error("fscanf: sizeA must be a non-negative integer"));
        }
        return Ok(SizeSpec::Count(raw as usize));
    }
    if numbers.len() == 2 {
        let rows = numbers[0];
        let cols = numbers[1];
        if !rows.is_finite() || rows < 1.0 || rows.fract() != 0.0 {
            return Err(fscanf_error("fscanf: sizeA rows must be a positive integer"));
        }
        if cols.is_infinite() && cols > 0.0 {
            return Ok(SizeSpec::Matrix {
                rows: rows as usize,
                cols: None,
            });
        }
        if !cols.is_finite() || cols < 0.0 || cols.fract() != 0.0 {
            return Err(fscanf_error("fscanf: sizeA columns must be a non-negative integer"));
        }
        return Ok(SizeSpec::Matrix {
            rows: rows as usize,
            cols: Some(cols as usize),
        });
    }
    Err(fscanf_error("fscanf: sizeA must be a scalar or a two-element vector"))
}

fn numeric_value(values: Vec<f64>, spec: SizeSpec) -> BuiltinResult<Value> {
    let (rows, cols) = match spec {
        SizeSpec::All => (values.len().max(1), 1),
        SizeSpec::Count(count) => (values.len().min(count).max(1), 1),
        SizeSpec::Matrix { rows, cols } => match cols {
            None => {
                let cols = if values.is_empty() {
                    0
                } else {
                    (values.len() + rows - 1) / rows
                };
                (rows, cols)
            }
            Some(cols) => {
                let capacity = rows * cols;
                let used = values.len().min(capacity);
                let effective_rows = rows.min(used.max(1));
                let effective_cols = if used <= rows {
                    1
                } else {
                    (used + rows - 1) / rows
                };
                (effective_rows, effective_cols)
            }
        },
    };
    if values.is_empty() {
        return Ok(Value::Tensor(
            Tensor::new(Vec::new(), vec![0, 0]).map_err(|detail| fscanf_error(detail))?,
        ));
    }
    let rows = rows.max(1);
    Ok(Value::Tensor(
        Tensor::new(values, vec![rows, cols.max(1)]).map_err(|detail| fscanf_error(detail))?,
    ))
}

fn text_value(bytes: Vec<u8>) -> BuiltinResult<Value> {
    let text: String = bytes.iter().map(|byte| *byte as char).collect();
    let value = CharArray::new_row(&text);
    Ok(Value::CharArray(value))
}

#[runtime_builtin(
    name = "fscanf",
    category = "io/filetext",
    summary = "Read formatted data from a file.",
    keywords = "fscanf,file,read,format,io,file identifier",
    accel = "cpu",
    type_resolver(crate::builtins::io::filetext::scan::fscanf_type_resolver),
    descriptor(crate::builtins::io::filetext::scan::FSCANF_DESCRIPTOR),
    builtin_path = "crate::builtins::io::filetext::scan"
)]
async fn fscanf_builtin(args: Vec<Value>) -> BuiltinResult<Value> {
    let mut gathered = Vec::with_capacity(args.len());
    for value in &args {
        gathered.push(gather_if_needed_async(value).await.map_err(map_control_flow)?);
    }
    if gathered.len() < 2 {
        return Err(fscanf_error(
            "fscanf: not enough input arguments",
        ));
    }
    if gathered.len() > 3 {
        return Err(fscanf_error("fscanf: too many input arguments"));
    }
    let fid = parse_fid(&gathered[0])?;
    if fid < 0 {
        return Err(fscanf_error("fscanf: file identifier must be non-negative"));
    }
    let format = extract_scalar_string(&gathered[1])
        .ok_or_else(|| fscanf_error("fscanf: format must be a character vector"))?;
    let spec = if gathered.len() == 3 {
        parse_size(&gathered[2])?
    } else {
        SizeSpec::All
    };
    if fid < 3 {
        return Err(fscanf_error(format!("fscanf: {ERROR_BAD_FID}")));
    }
    let handle = registry::shared_handle(fid)
        .ok_or_else(|| fscanf_error(format!("fscanf: {ERROR_BAD_FID}")))?;
    let mut guard = handle
        .lock()
        .map_err(|_| fscanf_error("fscanf: failed to lock file handle"))?;
    let file = guard
        .as_mut()
        .ok_or_else(|| fscanf_error(format!("fscanf: {ERROR_BAD_FID}")))?;

    let origin = file
        .stream_position()
        .map_err(|err| fscanf_error(format!("fscanf: unable to query position ({err})")))?;
    let mut buffer = Vec::new();
    file.read_to_end(&mut buffer)
        .map_err(|err| fscanf_error(format!("fscanf: unable to read file ({err})")))?;
    drop(guard);

    let tokens = parse_format(&format);
    let limit = match spec {
        SizeSpec::All => usize::MAX,
        SizeSpec::Count(count) => count.max(0),
        SizeSpec::Matrix { rows, cols } => match cols {
            None => usize::MAX,
            Some(cols) => rows.saturating_mul(cols),
        },
    };
    let (result, consumed, count) = scan(&tokens, &buffer, limit);
    let target = origin + consumed as u64;
    if let Some(handle) = registry::shared_handle(fid) {
        if let Ok(mut guard) = handle.lock() {
            if let Some(file) = guard.as_mut() {
                let _ = file.seek(SeekFrom::Start(target));
                if consumed >= buffer.len() {
                    registry::mark_eof_encountered(fid);
                }
            }
        }
    }

    let data = match result {
        ScanResult::Numeric(values) => numeric_value(values, spec)?,
        ScanResult::Text(bytes) => text_value(bytes)?,
    };
    match crate::output_count::current_output_count() {
        None => Ok(data),
        Some(0) => Ok(Value::OutputList(Vec::new())),
        Some(1) => Ok(Value::OutputList(vec![data])),
        Some(2) => Ok(Value::OutputList(vec![data, Value::Num(count as f64)])),
        Some(_) => Err(fscanf_error("fscanf: too many output arguments")),
    }
}
