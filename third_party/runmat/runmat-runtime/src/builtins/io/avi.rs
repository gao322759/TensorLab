//! MATLAB-compatible AVI container introspection builtins: `aviinfo` and
//! `avifinfo`.
//!
//! Only the RIFF/AVI header chunks are parsed (`avih`, the video `strh` and
//! `strf` records); no frame payload is decoded. Documented gaps: OpenDML
//! extended indexes, audio stream metadata, and non-AVI containers.

use std::fs;
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};

use runmat_builtins::{
    BuiltinCompletionPolicy, BuiltinDescriptor, BuiltinErrorDescriptor, BuiltinOutputMode,
    BuiltinParamArity, BuiltinParamDescriptor, BuiltinParamType, BuiltinSignatureDescriptor,
};
use runmat_macros::runtime_builtin;
use runmat_value::{CharArray, StructValue, Value};

use crate::builtins::common::fs::expand_user_path;
use crate::{build_runtime_error, gather_if_needed_async, BuiltinResult, RuntimeError};

const AVIINFO_NAME: &str = "aviinfo";
const AVIFINFO_NAME: &str = "avifinfo";
/// R2026a `avifinfo` reports this text for every AVI file it recognises.
const AVIFINFO_SIGNATURE: &str = "AVI-File";

const IN_FILE: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "filename",
    ty: BuiltinParamType::StringScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Name of the AVI file to inspect.",
}];

const OUT_INFO: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "info",
    ty: BuiltinParamType::Any,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Struct of AVI container metadata.",
}];

const OUT_TEXT: [BuiltinParamDescriptor; 1] = [BuiltinParamDescriptor {
    name: "fourcc",
    ty: BuiltinParamType::StringScalar,
    arity: BuiltinParamArity::Required,
    default: None,
    description: "Container identification text.",
}];

const AVIINFO_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "info = aviinfo(filename)",
    inputs: &IN_FILE,
    outputs: &OUT_INFO,
}];

const AVIFINFO_SIGNATURES: [BuiltinSignatureDescriptor; 1] = [BuiltinSignatureDescriptor {
    label: "fourcc = avifinfo(filename)",
    inputs: &IN_FILE,
    outputs: &OUT_TEXT,
}];

const ERR_OPEN: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.AVI.OPEN",
    identifier: Some("MATLAB:audiovideo:aviinfo:unableToOpenFile"),
    when: "The AVI file cannot be opened for reading.",
    message: "aviinfo: unable to open the file to read",
};
const ERR_CHUNK: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.AVI.CHUNK",
    identifier: Some("MATLAB:audiovideo:findchunk:unexpectedChunkType"),
    when: "The file does not start with a RIFF/AVI header.",
    message: "'RIFF' was not found as expected.",
};
const ERR_ARGUMENT: BuiltinErrorDescriptor = BuiltinErrorDescriptor {
    code: "RM.AVI.ARGUMENT",
    identifier: Some("MATLAB:audiovideo:aviinfo:invalidFilename"),
    when: "The filename argument is not a text scalar.",
    message: "aviinfo: invalid filename",
};
const AVI_ERRORS: [BuiltinErrorDescriptor; 3] = [ERR_OPEN, ERR_CHUNK, ERR_ARGUMENT];

macro_rules! descriptor {
    ($name:ident, $sigs:expr) => {
        pub const $name: BuiltinDescriptor = BuiltinDescriptor {
            signatures: &$sigs,
            output_mode: BuiltinOutputMode::Fixed,
            completion_policy: BuiltinCompletionPolicy::Public,
            errors: &AVI_ERRORS,
        };
    };
}

descriptor!(AVIINFO_DESCRIPTOR, AVIINFO_SIGNATURES);
descriptor!(AVIFINFO_DESCRIPTOR, AVIFINFO_SIGNATURES);

fn avi_error(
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

fn too_many_inputs(builtin: &'static str) -> RuntimeError {
    build_runtime_error("Too many input arguments.")
        .with_builtin(builtin)
        .with_identifier("MATLAB:TooManyInputs")
        .build()
}

fn resolve_path(value: &Value, builtin: &'static str) -> BuiltinResult<PathBuf> {
    let raw = match value {
        Value::String(text) => text.clone(),
        Value::CharArray(array) if array.rows == 1 => array.data.iter().collect(),
        Value::StringArray(array) if array.data.len() == 1 => array.data[0].clone(),
        _ => {
            return Err(avi_error(
                builtin,
                &ERR_ARGUMENT,
                format!("{builtin}: expected filename as a string scalar or character vector"),
            ))
        }
    };
    let expanded = expand_user_path(raw.trim(), builtin)
        .map_err(|msg| avi_error(builtin, &ERR_ARGUMENT, msg))?;
    Ok(Path::new(&expanded).to_path_buf())
}

#[runtime_builtin(
    name = "aviinfo",
    category = "io/audio",
    summary = "Return metadata from an AVI container file.",
    keywords = "aviinfo,avi,video,container,metadata,frames",
    accel = "cpu",
    type_resolver(crate::builtins::io::type_resolvers::struct_type),
    descriptor(crate::builtins::io::avi::AVIINFO_DESCRIPTOR),
    builtin_path = "crate::builtins::io::avi"
)]
async fn aviinfo_builtin(filename: Value, rest: Vec<Value>) -> BuiltinResult<Value> {
    if !rest.is_empty() {
        return Err(too_many_inputs(AVIINFO_NAME));
    }
    let filename = gather_if_needed_async(&filename)
        .await
        .map_err(|err| map_control_flow(AVIINFO_NAME, err))?;
    let path = resolve_path(&filename, AVIINFO_NAME)?;
    let bytes = fs::read(&path).map_err(|err| {
        avi_error(
            AVIINFO_NAME,
            &ERR_OPEN,
            format!(
                "aviinfo: unable to open the file to read, {} ({err})",
                path.display()
            ),
        )
    })?;
    let info = parse_avi_container(&bytes, AVIINFO_NAME)?;
    let modified = fs::metadata(&path)
        .ok()
        .and_then(|metadata| metadata.modified().ok());
    Ok(Value::Struct(info.into_struct(&path, modified)))
}

#[runtime_builtin(
    name = "avifinfo",
    category = "io/audio",
    summary = "Identify an AVI container file.",
    keywords = "avifinfo,avi,video,container,fourcc,identify",
    accel = "cpu",
    type_resolver(crate::builtins::io::type_resolvers::string_type),
    descriptor(crate::builtins::io::avi::AVIFINFO_DESCRIPTOR),
    builtin_path = "crate::builtins::io::avi"
)]
async fn avifinfo_builtin(filename: Value, rest: Vec<Value>) -> BuiltinResult<Value> {
    if !rest.is_empty() {
        return Err(too_many_inputs(AVIFINFO_NAME));
    }
    let filename = gather_if_needed_async(&filename)
        .await
        .map_err(|err| map_control_flow(AVIFINFO_NAME, err))?;
    // R2026a `avifinfo` never raises for non-AVI input; it returns a short
    // diagnostic character row instead (localised in MATLAB). Unreadable files
    // yield an empty character row.
    let text = match resolve_path(&filename, AVIFINFO_NAME)
        .ok()
        .and_then(|path| fs::read(path).ok())
    {
        Some(bytes) if is_avi_container(&bytes) => AVIFINFO_SIGNATURE.to_string(),
        Some(_) => "'RIFF' was not found as expected.".to_string(),
        None => String::new(),
    };
    Ok(Value::CharArray(CharArray::new_row(&text)))
}

// ---------------------------------------------------------------- container parsing

struct AviInfo {
    file_size: u64,
    num_frames: u32,
    frames_per_second: f64,
    width: u32,
    height: u32,
    image_type: &'static str,
    video_compression: String,
    quality: f64,
    num_colormap_entries: u32,
}

impl AviInfo {
    fn into_struct(&self, path: &Path, modified: Option<SystemTime>) -> StructValue {
        let mut info = StructValue::new();
        info.insert(
            "Filename",
            Value::CharArray(CharArray::new_row(&path.display().to_string())),
        );
        info.insert("FileSize", Value::Num(self.file_size as f64));
        info.insert(
            "FileModDate",
            Value::CharArray(CharArray::new_row(&format_mod_date(modified))),
        );
        info.insert("NumFrames", Value::Num(f64::from(self.num_frames)));
        info.insert(
            "FramesPerSecond",
            Value::Num(self.frames_per_second),
        );
        info.insert("Width", Value::Num(f64::from(self.width)));
        info.insert("Height", Value::Num(f64::from(self.height)));
        info.insert(
            "ImageType",
            Value::CharArray(CharArray::new_row(self.image_type)),
        );
        info.insert(
            "VideoCompression",
            Value::CharArray(CharArray::new_row(&self.video_compression)),
        );
        info.insert("Quality", Value::Num(self.quality));
        info.insert(
            "NumColormapEntries",
            Value::Num(f64::from(self.num_colormap_entries)),
        );
        info
    }
}

struct VideoStream {
    scale: u32,
    rate: u32,
    length: u32,
    quality: u32,
    width: i32,
    height: i32,
    bit_count: u16,
    compression: u32,
    clr_used: u32,
}

struct Chunk<'a> {
    fourcc: &'a [u8],
    start: usize,
    end: usize,
    next: usize,
}

fn is_avi_container(bytes: &[u8]) -> bool {
    bytes.len() >= 12 && &bytes[0..4] == b"RIFF" && &bytes[8..12] == b"AVI "
}

fn read_u16(bytes: &[u8], offset: usize) -> Option<u16> {
    bytes
        .get(offset..offset + 2)
        .map(|slice| u16::from_le_bytes([slice[0], slice[1]]))
}

fn read_u32(bytes: &[u8], offset: usize) -> Option<u32> {
    bytes
        .get(offset..offset + 4)
        .map(|slice| u32::from_le_bytes([slice[0], slice[1], slice[2], slice[3]]))
}

fn read_i32(bytes: &[u8], offset: usize) -> Option<i32> {
    read_u32(bytes, offset).map(|value| value as i32)
}

fn chunk_at(bytes: &[u8], offset: usize) -> Option<Chunk<'_>> {
    if offset + 8 > bytes.len() {
        return None;
    }
    let size = read_u32(bytes, offset + 4)? as usize;
    let start = offset + 8;
    let end = start.saturating_add(size).min(bytes.len());
    let mut next = start.saturating_add(size);
    if next % 2 == 1 {
        next += 1;
    }
    Some(Chunk {
        fourcc: &bytes[offset..offset + 4],
        start,
        end,
        next,
    })
}

fn parse_avi_container(bytes: &[u8], builtin: &'static str) -> BuiltinResult<AviInfo> {
    if !is_avi_container(bytes) {
        return Err(avi_error(
            builtin,
            &ERR_CHUNK,
            "'RIFF' was not found as expected.",
        ));
    }
    let mut main_header: Option<Vec<u8>> = None;
    let mut video: Option<VideoStream> = None;
    let mut offset = 12usize;
    while let Some(chunk) = chunk_at(bytes, offset) {
        if chunk.fourcc == b"LIST"
            && chunk.end >= chunk.start + 4
            && &bytes[chunk.start..chunk.start + 4] == b"hdrl"
        {
            walk_hdrl(bytes, chunk.start + 4, chunk.end, &mut main_header, &mut video);
        }
        if chunk.next <= offset {
            break;
        }
        offset = chunk.next;
    }

    let micro_per_frame = main_header
        .as_ref()
        .and_then(|header| read_u32(header, 0))
        .unwrap_or(0);
    let total_frames = main_header
        .as_ref()
        .and_then(|header| read_u32(header, 16))
        .unwrap_or(0);
    let header_width = main_header
        .as_ref()
        .and_then(|header| read_u32(header, 32))
        .unwrap_or(0);
    let header_height = main_header
        .as_ref()
        .and_then(|header| read_u32(header, 36))
        .unwrap_or(0);

    let stream = video.as_ref();
    let num_frames = if total_frames > 0 {
        total_frames
    } else {
        stream.map(|item| item.length).unwrap_or(0)
    };
    let frames_per_second = match stream {
        Some(item) if item.scale > 0 => f64::from(item.rate) / f64::from(item.scale),
        _ if micro_per_frame > 0 => 1_000_000.0 / f64::from(micro_per_frame),
        _ => 0.0,
    };
    let width = if header_width > 0 {
        header_width
    } else {
        stream
            .map(|item| item.width.unsigned_abs())
            .unwrap_or(0)
    };
    let height = if header_height > 0 {
        header_height
    } else {
        stream
            .map(|item| item.height.unsigned_abs())
            .unwrap_or(0)
    };

    let bit_count = stream.map(|item| item.bit_count).unwrap_or(0);
    let compression = stream.map(|item| item.compression).unwrap_or(0);
    let clr_used = stream.map(|item| item.clr_used).unwrap_or(0);
    let quality = stream.map(|item| item.quality).unwrap_or(0);

    let image_type = if bit_count <= 8 { "indexed" } else { "truecolor" };
    let num_colormap_entries = if (1..=8).contains(&bit_count) {
        if clr_used > 0 {
            clr_used
        } else {
            1u32 << bit_count
        }
    } else {
        0
    };
    let quality = if quality == u32::MAX {
        0.0
    } else {
        f64::from(quality)
    };

    Ok(AviInfo {
        file_size: bytes.len() as u64,
        num_frames,
        frames_per_second,
        width,
        height,
        image_type,
        video_compression: compression_label(compression),
        quality,
        num_colormap_entries,
    })
}

fn walk_hdrl(
    bytes: &[u8],
    start: usize,
    end: usize,
    main_header: &mut Option<Vec<u8>>,
    video: &mut Option<VideoStream>,
) {
    let mut offset = start;
    while offset + 8 <= end {
        let Some(chunk) = chunk_at(bytes, offset) else {
            break;
        };
        if chunk.fourcc == b"avih" {
            *main_header = Some(bytes[chunk.start..chunk.end].to_vec());
        } else if chunk.fourcc == b"LIST"
            && chunk.end >= chunk.start + 4
            && &bytes[chunk.start..chunk.start + 4] == b"strl"
        {
            if video.is_none() {
                *video = parse_stream_list(bytes, chunk.start + 4, chunk.end);
            }
        }
        if chunk.next <= offset {
            break;
        }
        offset = chunk.next;
    }
}

fn parse_stream_list(bytes: &[u8], start: usize, end: usize) -> Option<VideoStream> {
    let mut stream_header: Option<Vec<u8>> = None;
    let mut stream_format: Option<Vec<u8>> = None;
    let mut offset = start;
    while offset + 8 <= end {
        let Some(chunk) = chunk_at(bytes, offset) else {
            break;
        };
        if chunk.fourcc == b"strh" {
            stream_header = Some(bytes[chunk.start..chunk.end].to_vec());
        } else if chunk.fourcc == b"strf" {
            stream_format = Some(bytes[chunk.start..chunk.end].to_vec());
        }
        if chunk.next <= offset {
            break;
        }
        offset = chunk.next;
    }

    let header = stream_header?;
    if header.len() < 4 || &header[0..4] != b"vids" {
        return None;
    }
    let format = stream_format.unwrap_or_default();
    Some(VideoStream {
        scale: read_u32(&header, 20).unwrap_or(0),
        rate: read_u32(&header, 24).unwrap_or(0),
        length: read_u32(&header, 32).unwrap_or(0),
        quality: read_u32(&header, 40).unwrap_or(0),
        width: read_i32(&format, 4).unwrap_or(0),
        height: read_i32(&format, 8).unwrap_or(0),
        bit_count: read_u16(&format, 14).unwrap_or(0),
        compression: read_u32(&format, 16).unwrap_or(0),
        clr_used: read_u32(&format, 32).unwrap_or(0),
    })
}

fn compression_label(compression: u32) -> String {
    match compression {
        0 => "none".to_string(),
        1 => "RLE8".to_string(),
        2 => "RLE4".to_string(),
        3 => "BITFIELDS".to_string(),
        value => {
            let bytes = value.to_le_bytes();
            if bytes
                .iter()
                .all(|byte| byte.is_ascii_graphic() || *byte == b' ')
            {
                String::from_utf8_lossy(&bytes)
                    .trim_end_matches(' ')
                    .to_string()
            } else {
                format!("0x{value:08X}")
            }
        }
    }
}

// ---------------------------------------------------------------- date formatting

fn format_mod_date(modified: Option<SystemTime>) -> String {
    let Some(modified) = modified else {
        return String::new();
    };
    let seconds = modified
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_secs() as i64)
        .unwrap_or(0);
    let days = seconds.div_euclid(86_400);
    let second_of_day = seconds.rem_euclid(86_400);
    let (year, month, day) = civil_from_days(days);
    const MONTHS: [&str; 12] = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ];
    format!(
        "{day:02}-{}-{year:04} {:02}:{:02}:{:02}",
        MONTHS[(month - 1) as usize],
        second_of_day / 3_600,
        (second_of_day % 3_600) / 60,
        second_of_day % 60
    )
}

/// Howard Hinnant's civil-from-days algorithm (proleptic Gregorian, UTC).
fn civil_from_days(days: i64) -> (i64, u32, u32) {
    let z = days + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let day_of_era = z - era * 146_097;
    let year_of_era =
        (day_of_era - day_of_era / 1_460 + day_of_era / 36_524 - day_of_era / 146_096) / 365;
    let year = year_of_era + era * 400;
    let day_of_year = day_of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100);
    let month_prime = (5 * day_of_year + 2) / 153;
    let day = (day_of_year - (153 * month_prime + 2) / 5 + 1) as u32;
    let month = if month_prime < 10 {
        month_prime + 3
    } else {
        month_prime - 9
    } as u32;
    (year + i64::from(month <= 2), month, day)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn descriptors_expose_core_signatures() {
        assert_eq!(AVIINFO_DESCRIPTOR.signatures[0].label, "info = aviinfo(filename)");
        assert_eq!(
            AVIFINFO_DESCRIPTOR.signatures[0].label,
            "fourcc = avifinfo(filename)"
        );
    }

    #[test]
    fn compression_labels_follow_fourcc_codes() {
        assert_eq!(compression_label(0), "none");
        assert_eq!(compression_label(u32::from_le_bytes(*b"MJPG")), "MJPG");
        assert_eq!(compression_label(2), "RLE4");
    }

    #[test]
    fn non_riff_payloads_are_rejected() {
        assert!(!is_avi_container(b""));
        assert!(!is_avi_container(b"RIFF\0\0\0\0AVIX"));
        assert!(is_avi_container(b"RIFF\0\0\0\0AVI "));
    }

    #[test]
    fn civil_dates_round_trip_known_epochs() {
        assert_eq!(civil_from_days(0), (1970, 1, 1));
        assert_eq!(civil_from_days(19_723), (2024, 1, 1));
    }
}
