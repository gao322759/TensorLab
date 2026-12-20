function M = matchpairs(Cost, costUnmatched)
%MATCHPAIRS Linear assignment with row and column penalty.
%   M = MATCHPAIRS(Cost, costUnmatched) returns a P-by-2 matrix M of
%   matched row/column index pairs minimizing
%       SUM(Cost(i,j) over matched pairs)
%     + costUnmatched * (number of unmatched rows + unmatched columns).
%
%   Algorithm (clean-room): the problem is reduced to a square linear
%   assignment problem of size (n+m) by appending dummy rows and columns
%   whose entries are the unmatched penalty, then solved with the
%   classical O(n^3) Hungarian algorithm (Kuhn-Munkres) using dual
%   potentials and shortest augmenting paths. Textbook reference:
%   Kuhn (1955); Munkres (1957). The returned pairs are ordered by column
%   index, matching MATLAB's output order. No MathWorks sources were
%   consulted.

    if ~(strcmp(class(Cost), 'double') || strcmp(class(Cost), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(strcmp(class(costUnmatched), 'double') || strcmp(class(costUnmatched), 'single')) || numel(costUnmatched) ~= 1 || ~isreal(costUnmatched)
        error('MATLAB:matchpairs:InvalidPenalty', 'costUnmatched must be a real scalar.');
    end

    n = size(Cost, 1);
    m = size(Cost, 2);
    pen = real(costUnmatched);

    % A 1-by-1 Cost folds to a scalar in the kernel, where subscripting is
    % unsupported (K2); handle it without indexing.
    if n == 1 && m == 1
        if real(Cost) <= 2 * pen
            M = [1 1];
        else
            M = zeros(0, 2);
        end
        return;
    end

    mx = 0;
    for i = 1:n
        for j = 1:m
            cij = real(Cost(i, j));
            if cij > mx
                mx = cij;
            end
        end
    end
    big = 1e6 * (1 + mx + abs(pen));

    N = n + m;
    A = zeros(N, N);
    for i = 1:N
        for j = 1:N
            A(i, j) = big;
        end
    end
    for i = 1:n
        for j = 1:m
            A(i, j) = real(Cost(i, j));
        end
    end
    for i = 1:n
        A(i, m + i) = pen;
    end
    for j = 1:m
        A(n + j, j) = pen;
    end
    for i = 1:m
        for j = 1:n
            A(n + i, m + j) = 0;
        end
    end

    % Hungarian algorithm (rows 1..N assigned to columns 1..N).
    u = zeros(1, N + 1);
    v = zeros(1, N + 1);
    pcol = zeros(1, N + 1);   % pcol(c+1) = row currently assigned to column c
    way = zeros(1, N + 1);
    for i = 1:N
        pcol(1) = i;
        j0 = 0;
        minv = zeros(1, N + 1) + 1e18;
        used = zeros(1, N + 1);
        done = 0;
        while ~done
            used(j0 + 1) = 1;
            i0 = pcol(j0 + 1);
            delta = 1e18;
            j1 = -1;
            for j = 1:N
                if used(j + 1) == 0
                    cur = A(i0, j) - u(i0 + 1) - v(j + 1);
                    if cur < minv(j + 1)
                        minv(j + 1) = cur;
                        way(j + 1) = j0;
                    end
                    if minv(j + 1) < delta
                        delta = minv(j + 1);
                        j1 = j;
                    end
                end
            end
            for j = 0:N
                if used(j + 1) == 1
                    u(pcol(j + 1) + 1) = u(pcol(j + 1) + 1) + delta;
                    v(j + 1) = v(j + 1) - delta;
                else
                    minv(j + 1) = minv(j + 1) - delta;
                end
            end
            j0 = j1;
            if pcol(j0 + 1) == 0
                done = 1;
            end
        end
        done = 0;
        while ~done
            j1 = way(j0 + 1);
            pcol(j0 + 1) = pcol(j1 + 1);
            j0 = j1;
            if j0 == 0
                done = 1;
            end
        end
    end

    % Collect real (non-dummy) matched pairs.
    cnt = 0;
    rr = zeros(1, N + 1);
    cc = zeros(1, N + 1);
    for j = 1:N
        i = pcol(j + 1);
        if i >= 1 && i <= n && j <= m
            cnt = cnt + 1;
            rr(cnt) = i;
            cc(cnt) = j;
        end
    end

    % Sort pairs by column index (MATLAB orders the output by column).
    for a = 2:cnt
        keyr = rr(a);
        keyc = cc(a);
        b = a - 1;
        while b >= 1 && cc(b) > keyc
            rr(b + 1) = rr(b);
            cc(b + 1) = cc(b);
            b = b - 1;
        end
        rr(b + 1) = keyr;
        cc(b + 1) = keyc;
    end

    M = zeros(cnt, 2);
    for a = 1:cnt
        M(a, 1) = rr(a);
        M(a, 2) = cc(a);
    end
end
