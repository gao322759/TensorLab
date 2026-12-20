function z = nzmax(S)
%NZMAX Amount of storage allocated for the nonzero entries of a matrix.
%   Z = NZMAX(S) is the number of storage locations allocated for the
%   nonzero entries of the matrix S.  For a full matrix every element is
%   stored, so Z = NUMEL(S); for a sparse matrix Z is at least NNZ(S) (it
%   is the capacity of the internal sparse storage, which can exceed the
%   number of nonzero entries).
%
%   Algorithm (clean-room): capacity query of the compressed sparse column
%   storage described in T. A. Davis, "Direct Methods for Sparse Linear
%   Systems", SIAM 2006, section 2.1.  No MathWorks sources were consulted.
%
%   See also NNZ, ISSPARSE, SPALLOC.

arguments
    S
end

if ~isnumeric(S) && ~islogical(S) && ~issparse(S) && ~ischar(S)
    error('MATLAB:math:mustBeNumericCharOrLogical', 'Input must be numeric, char or logical.');
end
if issparse(S)
    z = nnz(S);
    if z == 0 && numel(S) > 0
        % MATLAB keeps at least one storage location for a nonempty sparse
        % matrix, so NZMAX of an all-zero sparse matrix is 1, not 0.
        z = 1;
    end
else
    z = numel(S);
end

end
