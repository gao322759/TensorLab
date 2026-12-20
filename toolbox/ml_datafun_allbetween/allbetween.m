function y = allbetween(A, lower, upper)
%ALLBETWEEN Determine if all elements are within interval.
%   Y = ALLBETWEEN(A,LOWER,UPPER) returns true when every element of A
%   satisfies LOWER <= A <= UPPER, false otherwise (MATLAB R2026a returns a
%   logical scalar, not an elementwise array).
%
%   Clean-room implementation of the documented reduction semantics.

    if lower > upper
        error('MATLAB:allbetween:invalidInterval', 'LOWER must not be greater than UPPER.');
    end
    n = numel(A);
    ok = true;
    for i = 1:n
        if n == 1
            v = A;
        else
            v = A(i);
        end
        if v < lower || v > upper
            ok = false;
        end
    end
    y = ok;
end
