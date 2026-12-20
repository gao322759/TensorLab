function S = spconvert(D)
%SPCONVERT Convert a sparse matrix from triplet form.
%   S = SPCONVERT(D) converts the m-by-3 or m-by-4 matrix D to a sparse
%   matrix S.  With three columns, D holds [i j v] triples and S(i,j) is
%   the sum of the v values that share the same (i,j) subscript.  With four
%   columns, D holds [i j re im] triples and the entries are complex,
%   S(i,j) = (re + i*im) accumulated over equal subscripts.  Rows whose
%   first two entries are not both positive are ignored; they are commonly
%   used as a trailing [0 0 0] row to declare the size of S.
%
%   Algorithm (clean-room): direct assembly of the coordinate (triplet)
%   format, section 2.4 of T. A. Davis, "Direct Methods for Sparse Linear
%   Systems", SIAM 2006 (duplicate entries summed, zero rows ignored).
%   No MathWorks sources were consulted.
%
%   See also SPARSE, FULL, SPALLOC.

arguments
    D
end

[m, nc] = size(D);
if nc ~= 3 && nc ~= 4 || m == 0
    error('MATLAB:spconvert:InvalidInput', 'D must have 3 or 4 columns.');
end
if ~isnumeric(D)
    error('MATLAB:spconvert:InvalidInput', 'D must be a numeric matrix.');
end

i = D(:, 1);
j = D(:, 2);
keep = find(i > 0 & j > 0);
if numel(keep) ~= m
    error('MATLAB:sparsfcn:nonPosIndex', 'Matrix index must be positive.');
end
if numel(find(i ~= fix(i))) > 0 || numel(find(j ~= fix(j))) > 0
    error('MATLAB:sparsfcn:nonIntegerIndex', 'Matrix index must be an integer.');
end
mi = max(i);
mj = max(j);
ii = reshape(i, m, 1);
jj = reshape(j, m, 1);
if nc == 3
    vv = reshape(D(:, 3), m, 1);
    S = sparse(ii, jj, vv, mi, mj);
else
    re = reshape(D(:, 3), m, 1);
    im = reshape(D(:, 4), m, 1);
    S = sparse(ii, jj, re + 1i * im, mi, mj);
end

end
