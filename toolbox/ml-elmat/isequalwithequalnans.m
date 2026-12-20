function y = isequalwithequalnans(a, b)
%ISEQUALWITHEQUALNANS True if arrays are equal, treating NaNs as equal.
%   Y = ISEQUALWITHEQUALNANS(A, B) is ISEQUAL except that NaN elements
%   are considered equal to each other.
%
%   m-layer workarounds (RunMat kernel limits, documented in RUN_REPORT):
%   - char input: convert via double() (kernel has no char==char and no
%     isnan on char; char is never NaN);
%   - complex a==b: compare real/imag parts componentwise (kernel has no
%     complex equality);
%   - empty input: return early (all() of an empty logical is true in
%     MATLAB; the kernel's `if` rejects an empty condition).
%
%   See also ISEQUAL, ISEQUALNAN.

    y = true;
    if ~isequal(size(a), size(b))
        y = false;
        return;
    end
    if numel(a) == 0
        return;
    end
    if isreal(a) && isreal(b)
        eq = (double(a) == double(b));   % kernel has no char == char
    else
        eq = (real(a) == real(b)) & (imag(a) == imag(b));
    end
    if ~all(eq | (isnan(double(a)) & isnan(double(b))))
        y = false;
        return;
    end
end
