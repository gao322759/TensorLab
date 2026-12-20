function [count, h, parent, post, R] = symbfact(S)
%SYMBFACT Symbolic factorization analysis.
%   [COUNT,H,PARENT,POST,R] = SYMBFACT(S) performs the symbolic Cholesky
%   factorization of the symmetric matrix S and returns
%   COUNT  - number of nonzeros in each column of the Cholesky factor,
%   H      - height of each node in the elimination tree,
%   PARENT - elimination tree parent of each column (0 for a root),
%   POST   - postorder of the elimination tree,
%   R      - sparsity pattern of the upper Cholesky factor.
%
%   Algorithm (clean-room): right-looking symbolic elimination on the
%   pattern of S + S' (fill path theorem, Rose-Tarjan-Tinney 1976).
%   No MathWorks sources were consulted.
%
%   See also CHOL, SYMAMD.

    if ~(strcmp(class(S), 'double') || strcmp(class(S), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if size(S, 1) ~= size(S, 2)
        error('MATLAB:symbfact:Square', 'Matrix must be square.');
    end

    n = size(S, 1);
    A = full(S) ~= 0;
    L = zeros(n, n);
    for i = 1:n
        L(i, i) = 1;
        for j = 1:n
            if A(i, j) ~= 0 || A(j, i) ~= 0
                L(i, j) = 1;
            end
        end
    end

    countv = zeros(1, n + 1);
    parentv = zeros(1, n + 1);
    for k = 1:n
        c = 1;
        pmin = 0;
        for i = k+1:n
            if L(i, k) ~= 0
                c = c + 1;
                if pmin == 0
                    pmin = i;
                end
            end
        end
        countv(1, k) = c;
        parentv(1, k) = pmin;
        for i = k+1:n
            if L(i, k) ~= 0
                for j = k+1:n
                    if L(k, j) ~= 0
                        L(i, j) = 1;
                    end
                end
            end
        end
    end

    % Elimination-tree heights (longest downward path). Parents always
    % have a larger index than their children, so ascending order works.
    hv = zeros(1, n + 1);
    for k = 1:n
        pk = parentv(1, k);
        if pk >= 1
            if hv(1, k) + 1 > hv(1, pk)
                hv(1, pk) = hv(1, k) + 1;
            end
        end
    end

    % Postorder of the elimination forest via depth-first traversal.
    postv = zeros(1, n + 1);
    state = zeros(1, n + 1);
    np = 0;
    for root = 1:n
        if parentv(1, root) == 0 && state(1, root) == 0
            stack = zeros(1, n + 1);
            sp = 1;
            stack(1) = root;
            state(1, root) = 1;
            while sp >= 1
                node = stack(sp);
                child = 0;
                for ch = 1:n
                    if parentv(1, ch) == node && state(1, ch) == 0 && child == 0
                        child = ch;
                    end
                end
                if child > 0
                    state(1, child) = 1;
                    sp = sp + 1;
                    stack(sp) = child;
                else
                    state(1, node) = 2;
                    np = np + 1;
                    postv(1, np) = node;
                    sp = sp - 1;
                end
            end
        end
    end

    % Upper Cholesky pattern R = transpose of the lower factor pattern.
    Ru = zeros(n, n);
    for i = 1:n
        for j = 1:n
            if L(i, j) ~= 0
                Ru(j, i) = 1;
            end
        end
    end

    count = countv(1, 1:n);
    h = hv(1, 1:n);
    parent = parentv(1, 1:n);
    post = postv(1, 1:n);
    R = sparse(Ru);
end
