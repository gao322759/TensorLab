function mustBeMatrix(x)
%MUSTBEMATRIX Validate that an input is a 2-D array.
%   MUSTBEMATRIX(X) throws an error unless X is a matrix (a 2-D array).
%
%   Clean-room implementation.  Documented gap: the argument-name form is not
%   supported.

    d = size(x);
    if numel(d) > 2
        error('MATLAB:validators:mustBeMatrix', 'Value must be a matrix.');
    end
end
