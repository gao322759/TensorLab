function B = tail(A, n)
%TAIL Last rows of an array.
%   B = TAIL(A) returns the last eight rows of A (all rows when A has fewer).
%   B = TAIL(A,N) returns the last N rows.
%
%   Clean-room implementation of the documented row slicing.

    arguments
        A
        n = 8
    end

    d = size(A);
    if numel(d) ~= 2
        error('MATLAB:tail:invalidInput', 'A must be a matrix.');
    end
    m = d(1);
    nc = d(2);
    start = m - n + 1;
    if start < 1
        start = 1;
    end
    if start > m
        start = m + 1;
    end
    rows = m - start + 1;
    if rows < 0
        rows = 0;
    end
    B = zeros(rows, nc);
    for i = 1:rows
        for j = 1:nc
            B(i, j) = A(start + i - 1, j);
        end
    end
end
