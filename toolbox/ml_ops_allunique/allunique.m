function tf = allunique(A)
%ALLUNIQUE True if all elements are unique.
%   TF = ALLUNIQUE(A) returns true (1) when no element of A is repeated,
%   and false (0) otherwise. Elements are compared by absolute difference,
%   so complex values are supported.
%
%   Algorithm (clean-room): pairwise comparison of all elements (O(N^2),
%   adequate for 1-D data). No MathWorks sources were consulted.
%
%   See also UNIQUE, NUMUNIQUE, UNIQUETOL.

    n = numel(A);
    tf = 1;
    for i = 1:n
        for j = i+1:n
            if abs(A(i) - A(j)) == 0
                tf = 0;
            end
        end
    end
end
