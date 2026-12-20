function mustBeRow(x)
%MUSTBEROW Validate that an input is a row vector.
%   MUSTBEROW(X) throws an error unless X has at most one row (a row vector or
%   scalar).
%
%   Clean-room implementation.  Documented gap: the argument-name form is not
%   supported.

    d = size(x);
    if d(1) > 1
        error('MATLAB:validators:mustBeRow', 'Value must be a row vector.');
    end
end
