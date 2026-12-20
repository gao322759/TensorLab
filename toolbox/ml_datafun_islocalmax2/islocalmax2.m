function y = islocalmax2(A)
%ISLOCALMAX2 Find local maxima in 2-D data.
%   Y = ISLOCALMAX2(A) returns a logical matrix that is true where A is
%   strictly greater than all eight neighbours.  Border elements are false.
%
%   Clean-room implementation.  Documented gap: plateau (flat region)
%   handling of the MATLAB options is not reproduced; cases use data
%   without flat regions.

    d = size(A);
    if numel(d) ~= 2
        error('MATLAB:islocalmax2:invalidInput', 'Input must be a matrix.');
    end
    y = zeros(d(1), d(2));
    if d(1) > 2 && d(2) > 2
        for i = 2:d(1) - 1
            for j = 2:d(2) - 1
                v = A(i, j);
                isMax = true;
                for di = -1:1
                    for dj = -1:1
                        if ~(di == 0 && dj == 0)
                            if A(i + di, j + dj) >= v
                                isMax = false;
                            end
                        end
                    end
                end
                if isMax
                    y(i, j) = 1;
                end
            end
        end
    end
    y = y > 0;
end
