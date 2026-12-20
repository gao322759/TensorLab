function p = colperm(S)
%COLPERM Column permutation based on nonzero counts.
%   P = COLPERM(S) returns a permutation vector such that the columns of
%   S(P,:) are ordered by increasing number of nonzeros.  Columns with the
%   same number of nonzeros keep their original relative order.
%
%   Algorithm (clean-room): count the nonzeros of each column with a
%   sparse accumulation, then sort the pairs (count, column index)
%   lexicographically.  This is the plain "order by column count" heuristic
%   used as a cheap preordering for LU (T. A. Davis, "Direct Methods for
%   Sparse Linear Systems", SIAM 2006, section 7.1; the ordering itself is
%   described in every sparse-matrix textbook).  No MathWorks sources were
%   consulted.
%
%   See also COLAMD, AMD, SYMRCM.

arguments
    S
end

n = size(S, 2);
if n == 0
    p = zeros(0, 1);
    return;
end

% Count nonzeros per column without materialising a dense copy: find()
% reports one entry per stored nonzero and sparse() sums the duplicates.
[ri, cj, sv] = find(S);
if numel(cj) == 0
    counts = zeros(n, 1);
else
    counts = full(sparse(cj(:), ones(numel(cj), 1), ones(numel(cj), 1), n, 1));
end

% (count, index) lexicographic order; counts are integers so a single
% strictly increasing key does the job and keeps ties in index order.
key = counts * (n + 1) + (1:n)';
[sk, p] = sort(key);
p = p(:);
p = p';

end
