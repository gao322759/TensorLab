function y = islocalmin2(A)
%ISLOCALMIN2 Find local minima in 2-D data.
%   Y = ISLOCALMIN2(A) returns a logical matrix that is true where A is
%   strictly less than all eight neighbours.  Border elements are false.
%
%   Clean-room implementation.  Documented gap: plateau (flat region)
%   handling of the MATLAB options is not reproduced; cases use data
%   without flat regions.

    d = size(A);
    if numel(d) ~= 2
        error('MATLAB:islocalmin2:invalidInput', 'Input must be a matrix.');
    end
    y = zeros(d(1), d(2));
    if d(1) > 2 && d(2) > 2
        for i = 2:d(1) - 1
            for j = 2:d(2) - 1
                v = A(i, j);
                isMin = true;
                for di = -1:1
                    for dj = -1:1
                        if ~(di == 0 && dj == 0)
                            if A(i + di, j + dj) <= v
                                isMin = false;
                            end
                        end
                    end
                end
                if isMin
                    y(i, j) = 1;
                end
            end
        end
    end
    y = y > 0;
end
