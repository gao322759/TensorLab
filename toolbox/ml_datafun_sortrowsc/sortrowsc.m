function Y = sortrowsc(A, direction)
%SORTROWSC Sort rows with per-column directions.
%   Y = SORTROWSC(A,DIRECTION) sorts the rows of A.  DIRECTION is 'ascend',
%   'descend' or a cell array with one direction per column.  The sort is
%   stable.
%
%   Clean-room implementation: stable bubble sort with a lexicographic
%   per-column comparator.

    d = size(A);
    if numel(d) ~= 2
        error('MATLAB:sortrowsc:invalidInput', 'A must be a matrix.');
    end
    m = d(1);
    n = d(2);

    sgn = ones(1, n);
    isCell = strcmp(class(direction), 'cell');
    if isCell
        if numel(direction) ~= n
            error('MATLAB:sortrowsc:invalidDirection', 'Direction cell must have one entry per column.');
        end
        for j = 1:n
            tok = char(direction(j));
            if strcmp(tok, 'descend')
                sgn(1, j) = -1;
            elseif ~strcmp(tok, 'ascend')
                error('MATLAB:sortrowsc:invalidDirection', 'Direction must be ascend or descend.');
            end
        end
    elseif strcmp(class(direction), 'char')
        if strcmp(direction, 'descend')
            sgn = -ones(1, n);
        elseif ~strcmp(direction, 'ascend')
            error('MATLAB:sortrowsc:invalidDirection', 'Direction must be ascend or descend.');
        end
    else
        error('MATLAB:sortrowsc:invalidDirection', 'Direction must be a character vector or cell array.');
    end

    Y = zeros(m, n);
    for i = 1:m
        for j = 1:n
            Y(i, j) = A(i, j);
        end
    end

    for pass = 1:m - 1
        for i = 1:m - pass
            cmp = 0;
            for j = 1:n
                if cmp == 0
                    if Y(i, j) < Y(i + 1, j)
                        cmp = -sgn(1, j);
                    elseif Y(i, j) > Y(i + 1, j)
                        cmp = sgn(1, j);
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
end
