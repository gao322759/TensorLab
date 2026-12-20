function tf = isbanded(A, lower, upper)
%ISBANDED Determine whether a matrix is banded within specified bandwidths.
%   TF = ISBANDED(A,LOWER,UPPER) is true when every element of A outside the
%   band satisfies A(i,j) == 0 for i > j+LOWER (lower band) and
%   j > i+UPPER (upper band).
%
%   MATLAB R2026a semantics (documented): both bandwidths are required,
%   non-negative integer scalars; the predicate applies to full and sparse
%   arrays alike (this kernel has no sparse storage, so the test walks the
%   full array).
%
%   Reference: band-membership predicate as documented by MATLAB; the
%   bandwidth definition is the textbook one (Golub & Van Loan,
%   Matrix Computations, 4th ed., §1.2.3).
    arguments
        A
        lower
        upper
    end
    if lower < 0 || upper < 0 || lower ~= fix(lower) || upper ~= fix(upper)
        error('MATLAB:isbanded:nonNegIntScalar', ...
              'Bandwidths must be nonnegative integer scalars.');
    end
    [m, n] = size(A);
    tf = true;
    for j = 1:n
        for i = 1:m
            if (i - j > lower) || (j - i > upper)
                re = real(A(i, j));
                im = imag(A(i, j));
                if (re ~= 0) || (im ~= 0)
                    tf = false;
                end
            end
        end
    end
end
