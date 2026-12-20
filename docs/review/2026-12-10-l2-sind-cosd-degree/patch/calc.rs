// Offline re-implementation of the proposed C-level fix, for pre-window numeric
// checking only.  This is NOT the kernel: it copies the algorithm from
// DESIGN-C.md into a standalone program so the 42-point grid can be re-scored
// before a build window exists.  Values come from the same libm the kernel uses
// (same toolchain), but this is still a prediction, not the fixed builtin.

const DEG_TO_RAD: f64 = std::f64::consts::PI / 180.0;

fn reduce_degrees(angle: f64) -> Option<f64> {
    if !angle.is_finite() {
        return None;
    }
    let wrapped = angle.rem_euclid(360.0);
    Some(if wrapped > 180.0 { wrapped - 360.0 } else { wrapped })
}

fn quadrant_split(angle: f64) -> Option<(f64, u8)> {
    if !angle.is_finite() {
        return None;
    }
    let r = angle.abs() % 360.0;
    let a0 = r % 90.0;
    let q = ((r - a0) / 90.0) as u8;
    Some((a0, q))
}

fn sin_cos_residual(a0: f64) -> (f64, f64) {
    if a0 > 45.0 {
        let b = 90.0 - a0;
        let angle = b * DEG_TO_RAD;
        (angle.cos(), angle.sin())
    } else {
        let angle = a0 * DEG_TO_RAD;
        (angle.sin(), angle.cos())
    }
}

fn sind_scalar(x: f64) -> f64 {
    let Some(phi) = reduce_degrees(x) else {
        return f64::NAN;
    };
    if phi == 0.0 || phi == 180.0 {
        f64::copysign(0.0, x)
    } else if phi == 90.0 {
        1.0
    } else if phi == -90.0 {
        -1.0
    } else if phi == 30.0 || phi == 150.0 {
        0.5
    } else if phi == -30.0 || phi == -150.0 {
        -0.5
    } else {
        let (a0, q) = quadrant_split(x).expect("finite");
        let (sa, ca) = sin_cos_residual(a0);
        let v = match q {
            0 => sa,
            1 => ca,
            2 => -sa,
            _ => -ca,
        };
        let v = if x.is_sign_negative() { -v } else { v };
        if v == 0.0 {
            f64::copysign(0.0, x)
        } else {
            v
        }
    }
}

fn cosd_scalar(x: f64) -> f64 {
    let Some(phi) = reduce_degrees(x) else {
        return f64::NAN;
    };
    if phi == 0.0 {
        1.0
    } else if phi == 180.0 {
        -1.0
    } else if phi == 90.0 || phi == -90.0 {
        0.0
    } else if phi == 60.0 || phi == -60.0 {
        0.5
    } else if phi == 120.0 || phi == -120.0 {
        -0.5
    } else {
        let (a0, q) = quadrant_split(x).expect("finite");
        let (sa, ca) = sin_cos_residual(a0);
        let v = match q {
            0 => ca,
            1 => -sa,
            2 => -ca,
            _ => sa,
        };
        if v == 0.0 {
            0.0
        } else {
            v
        }
    }
}

fn fmt(v: f64) -> String {
    if v.is_nan() {
        "NaN".to_string()
    } else if v == f64::INFINITY {
        "Inf".to_string()
    } else if v == f64::NEG_INFINITY {
        "-Inf".to_string()
    } else if v == 0.0 && v.is_sign_negative() {
        "-0".to_string()
    } else {
        format!("{:.17e}", v)
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let path = &args[1];
    let text = std::fs::read_to_string(path).expect("grid.tsv");
    for line in text.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        let mut it = line.split('\t');
        let id = it.next().unwrap().trim().to_string();
        let xs = it.next().unwrap().trim();
        // grid.tsv ids are bare numbers ("01"); deg_grid.m prints "p01".
        let id = if id.starts_with('p') {
            id
        } else {
            format!("p{}", id)
        };
        let x: f64 = xs.parse().expect("x");
        let s = sind_scalar(x);
        let c = cosd_scalar(x);
        println!(
            "{}  {} | {} | {} | {}",
            id,
            fmt(s),
            fmt(1.0 / s),
            fmt(c),
            fmt(1.0 / c)
        );
    }
    println!("ENGINE=offline-rust-reimpl");
}
