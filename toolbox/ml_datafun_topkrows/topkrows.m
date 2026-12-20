function B = topkrows(X, k, cols)
%TOPKROWS Top rows of a matrix.
%   B = TOPKROWS(X,K) returns the K rows of X sorted in descending order by
%   all columns (left to right).  B = TOPKROWS(X,K,COLS) sorts by the columns
%   listed in COLS, in that order, descending.
%
%   Clean-room implementation: stable bubble sort with a lexicographic
%   descending comparator, then the first K rows.

    arguments
        X
        k
        cols = []
    end

    d = size(X);
    if numel(d) ~= 2
        error('MATLAB:topkrows:invalidInput', 'X must be a matrix.');
    end
    m = d(1);
    n = d(2);
    if numel(cols) == 0
        cols = 1:n;
    end
    nc = numel(cols);
    for j = 1:nc
        if cols(j) < 1 || cols(j) > n
            error('MATLAB:topkrows:invalidColumn', 'Column index out of range.');
        end
    end

    Y = zeros(m, n);
    for i = 1:m
        for j = 1:n
            Y(i, j) = X(i, j);
        end
    end
    for pass = 1:m - 1
        for i = 1:m - pass
            cmp = 0;
            for j = 1:nc
                c = cols(j);
                if cmp == 0
                    if Y(i, c) > Y(i + 1, c)
                        cmp = -1;
                    elseif Y(i, c) < Y(i + 1, c)
                        cmp = 1;
                    end
                end
            end
            if cmp > 0
                tmp = zeros(1, n);
                for j = 1:n
                    tmp(1, j) = Y(i, j);
                end
                for j = 1:n
                    Y(i, j) = Y(i + 1, j);
                end
                for j = 1:n
                    Y(i + 1, j) = tmp(1, j);
                end
            end
        end
    end

    if k > m
        k = m;
    end
    if k < 0
        error('MATLAB:topkrows:invalidK', 'K must be nonnegative.');
    end
    B = zeros(k, n);
    for i = 1:k
        for j = 1:n
            B(i, j) = Y(i, j);
        end
    end
end
