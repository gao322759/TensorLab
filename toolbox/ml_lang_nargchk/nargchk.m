function msg = nargchk(low, high, n)
%NARGCHK Validate number of input arguments (not recommended).
%   MSG = NARGCHK(LOW,HIGH,N) returns an empty double ([]) when
%   LOW <= N <= HIGH, otherwise a message stating that there are too few
%   ("Not enough input arguments.") or too many ("Too many input
%   arguments.") inputs.  MATLAB R2026a returns [] (double) for the valid
%   case and a character vector for the messages.
%
%   Clean-room implementation of the documented semantics (comparison of
%   three scalar values).  MATLAB returns a localized message; this
%   implementation returns the English text, so the white-box cases compare
%   only emptiness, not the wording.

    msg = [];
    if n < low
        msg = 'Not enough input arguments.';
    elseif n > high
        msg = 'Too many input arguments.';
    end
end
