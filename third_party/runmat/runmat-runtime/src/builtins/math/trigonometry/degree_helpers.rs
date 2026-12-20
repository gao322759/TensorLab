//! Internal helpers shared by the MATLAB-compatible degree-trig builtins
//! (`sind`, `cosd`, `tand`).
//!
//! The reduction routine maps any finite angle (in degrees) into the
//! canonical half-open range `(-180.0, 180.0]`, using a sign convention
//! that makes the exact-value tables in each builtin straightforward to
//! consult. Non-finite inputs are propagated as `None` so callers can
//! emit `NaN` without further bookkeeping.

#[inline]
pub(super) fn reduce_degrees(angle: f64) -> Option<f64> {
    if !angle.is_finite() {
        return None;
    }
    let wrapped = angle.rem_euclid(360.0);
    let reduced = if wrapped > 180.0 {
        wrapped - 360.0
    } else {
        wrapped
    };
    Some(reduced)
}

const DEG_TO_RAD: f64 = std::f64::consts::PI / 180.0;

/// Splits a finite degree angle into a quadrant index `q` and a residual `a0`
/// such that `|angle| = 360k + 90q + a0` with `a0` in `[0, 90)`.
///
/// Every step is exact. `%` on `f64` is IEEE `fmod`, and the remainder of an
/// exactly representable dividend is itself exact, so `|angle| = 360k + r` and
/// `r = 90q + a0` hold in the real numbers, not merely approximately. The
/// subtraction `r - a0` is a multiple of 90 and exactly representable, which
/// makes `(r - a0) / 90.0` exact too.
///
/// The magnitude is used on purpose: `cos` is even and `sin` is odd, so all the
/// quadrant information lives in `|angle|` and the caller restores the sign
/// afterwards.
///
/// NOTE: do not compute `q` as `(r / 90.0) as u8`. For `r = 90.0 - ulp` that
/// quotient rounds up to `1.0`, `q` becomes 1 and `a0` would come out negative.
pub(super) fn quadrant_split(angle: f64) -> Option<(f64, u8)> {
    if !angle.is_finite() {
        return None;
    }
    let r = angle.abs() % 360.0;
    let a0 = r % 90.0;
    let q = ((r - a0) / 90.0) as u8;
    Some((a0, q))
}

/// `sin` and `cos` of a residual `a0` in `[0, 90)` degrees.
///
/// The work is done on `b = min(a0, 90 - a0) <= 45` so that neither value
/// suffers cancellation near the poles; the two identities used are
/// `sin(90 - t) = cos t` and `cos(90 - t) = sin t`. The subtraction `90 - a0`
/// is exact on `[45, 90]` by the Sterbenz lemma (`a0 / 2 <= 90 <= 2 * a0`).
pub(super) fn sin_cos_residual(a0: f64) -> (f64, f64) {
    if a0 > 45.0 {
        let b = 90.0 - a0;
        let angle = b * DEG_TO_RAD;
        // sin(a0) = sin(90 - b) = cos(b); cos(a0) = cos(90 - b) = sin(b)
        (angle.cos(), angle.sin())
    } else {
        let angle = a0 * DEG_TO_RAD;
        (angle.sin(), angle.cos())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reduce_degrees_handles_canonical_angles() {
        assert_eq!(reduce_degrees(0.0), Some(0.0));
        assert_eq!(reduce_degrees(30.0), Some(30.0));
        assert_eq!(reduce_degrees(90.0), Some(90.0));
        assert_eq!(reduce_degrees(180.0), Some(180.0));
        assert_eq!(reduce_degrees(-180.0), Some(180.0));
        assert_eq!(reduce_degrees(270.0), Some(-90.0));
        assert_eq!(reduce_degrees(-270.0), Some(90.0));
        assert_eq!(reduce_degrees(360.0), Some(0.0));
        assert_eq!(reduce_degrees(-360.0), Some(0.0));
        assert_eq!(reduce_degrees(720.0), Some(0.0));
        assert_eq!(reduce_degrees(-30.0), Some(-30.0));
    }

    #[test]
    fn reduce_degrees_rejects_nonfinite() {
        assert!(reduce_degrees(f64::NAN).is_none());
        assert!(reduce_degrees(f64::INFINITY).is_none());
        assert!(reduce_degrees(f64::NEG_INFINITY).is_none());
    }
}
