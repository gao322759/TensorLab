function [p, q] = etree(A, typ)
%ETREE Elimination tree of a symmetric (or column/row) matrix pattern.
%   P = ETREE(A) is the elimination tree of the symmetric matrix A; only
%   the strictly upper triangular part of A is used, so A does not have to
%   be symmetric.
%   P = ETREE(A,TYPE) selects the pattern: "sym" (default, triu(A)),
%   "lo" (tril(A)), "col" (pattern of A'*A) or "row" (pattern of A*A').
%   [P,Q] = ETREE(...) also returns the postorder Q of the tree.
%
%   Algorithm (clean-room): the union-find elimination-tree construction of
%   J. W. H. Liu, "A compact row storage scheme for Cholesky factors using
%   elimination trees", ACM TOMS 12(2), 1986, section 2, with the standard
%   path-compression while-loop; postordering and the "col"/"row" variants
%   follow T. A. Davis, "Direct Methods for Sparse Linear Systems",
%   SIAM 2006, sections 4.1 and 4.2.  No MathWorks sources were consulted.
%
%   See also AMD, COLAMD, SYMRCM.

arguments
    A
    typ = 'sym'
end

[m, n] = size(A);
if m ~= n
    error('MATLAB:etree:InvalidInput', 'Matrix must be square.');
end
if ~strcmp(typ, 'sym') && ~strcmp(typ, 'lo') && ~strcmp(typ, 'col') && ~strcmp(typ, 'row')
    error('MATLAB:etree:InvalidInput', 'Unknown elimination tree type.');
end
if issparse(A)
    A = full(A);
end
if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single'))
    error('MATLAB:etree:InvalidInput', 'Matrix must be double or single.');
end

p = zeros(1, n);
q = zeros(1, n);
if n == 0
    return;
end
if n == 1
    p = 0;
    q = 1;
    return;
end

% Pattern used for the tree: strict upper triangle of the (possibly
% symmetrised) matrix.
if strcmp(typ, 'sym')
    U = triu(A, 1) ~= 0;
elseif strcmp(typ, 'lo')
    U = (tril(A, -1) ~= 0)';
elseif strcmp(typ, 'col')
    B = abs(A);
    U = triu((B' * B) ~= 0, 1);
else
    B = abs(A);
    U = triu((B * B') ~= 0, 1);
end

for j = 2:n
    rows = find(U(1:j-1, j));
    nr = numel(rows);
    k = 1;
    while k <= nr
        r = rows(k);
        while p(r) ~= 0 && p(r) ~= j
            r = p(r);
        end
        if p(r) == 0
            p(r) = j;
        end
        k = k + 1;
    end
end

% Postorder of the forest: roots in increasing order, children in
% increasing order, nodes emitted when their subtree is finished.
Ch = zeros(n, n);
for i = 1:n
    if p(i) > 0
        Ch(p(i), i) = 1;
    end
end
stack = zeros(1, n);
cursor = zeros(1, n);
kk = 0;
root = 1;
while root <= n
    if p(root) ~= 0
        root = root + 1;
    else
        sp = 1;
        stack(1) = root;
        cursor(1) = 1;
        while sp > 0
            nd = stack(sp);
            c = cursor(sp);
            child = 0;
            while c <= n
                if Ch(nd, c) ~= 0
                    child = c;
                    break;
                end
                c = c + 1;
            end
            if child == 0
                kk = kk + 1;
                q(kk) = nd;
                sp = sp - 1;
            else
                cursor(sp) = c + 1;
                sp = sp + 1;
                stack(sp) = child;
                cursor(sp) = 1;
            end
        end
        root = root + 1;
    end
end

end
