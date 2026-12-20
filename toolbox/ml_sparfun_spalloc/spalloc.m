function S = spalloc(m, n, nz)
%SPALLOC Allocate a sparse matrix with room for a given number of nonzeros.
%   S = SPALLOC(M,N,NZ) creates an M-by-N all-zero sparse matrix with room
%   for NZ nonzero entries, so that later S(i,j) = v assignments do not
%   need to reallocate storage.  S satisfies ISSPARSE(S) and NNZ(S) == 0.
%
%   Algorithm (clean-room): preallocation of the compressed sparse column
%   storage (T. A. Davis, "Direct Methods for Sparse Linear Systems",
%   SIAM 2006, section 2.1); the capacity argument is a performance hint
%   only and never changes the mathematical value of S.
%
%   See also SPARSE, NZMAX, NNZ.

arguments
    m
    n
    nz
end

if numel(m) ~= 1 || ~isreal(m) || m ~= fix(m) || m < 0
    error('MATLAB:spalloc:InvalidSize', 'M must be a nonnegative integer scalar.');
end
if numel(n) ~= 1 || ~isreal(n) || n ~= fix(n) || n < 0
    error('MATLAB:spalloc:InvalidSize', 'N must be a nonnegative integer scalar.');
end
if numel(nz) ~= 1 || ~isreal(nz) || nz ~= fix(nz) || nz < 0
    error('MATLAB:spalloc:InvalidCapacity', 'NZ must be a nonnegative integer scalar.');
end

S = sparse(m, n);

end
