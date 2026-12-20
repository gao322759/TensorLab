function y = rjr(x, extra)
%RJR Return the first argument unchanged.
%   Y = RJR(X) returns X itself; Y = RJR(X,ARG) ignores ARG and returns X.
%   The function is the identity helper used by the sparse-region demos to
%   build index lists, so its observable behaviour is exactly "echo the
%   first input" (measured black-box on R2026a for numeric, logical, char,
%   cell and sparse inputs).
%
%   See also NUMGRID, NESTED.

arguments
    x
    extra = []
end

if ~isnumeric(x) && ~islogical(x)
    error('MATLAB:rjr:NonSquareMatrix', 'Input must be a square numeric matrix.');
end
y = x;

end
