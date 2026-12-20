function cnt = numunique(A)
%NUMUNIQUE Number of unique elements.
%   CNT = NUMUNIQUE(A) returns the number of distinct values in A.
%
%   Algorithm (clean-room): count elements whose value has not appeared
%   earlier (O(N^2) scan). No MathWorks sources were consulted.
%
%   See also ALLUNIQUE, UNIQUE, UNIQUETOL.

    n = numel(A);
    cnt = 0;
    for i = 1:n
        dup = 0;
        for j = 1:i-1
            if abs(A(i) - A(j)) == 0
                dup = 1;
            end
        end
        if dup == 0
            cnt = cnt + 1;
        end
    end
end
