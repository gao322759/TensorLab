function tf = isapprox(A, B)
%ISAPPROX Elementwise approximate equality.
%   TF = ISAPPROX(A,B) returns a logical array that is true where A and B
%   are approximately equal, using the relative tolerance
%   ABS(A-B) <= 1E-6*MAX(ABS(A),ABS(B)).
%
%   Algorithm (clean-room): relative-difference test. The tolerance-level
%   options ('verytight'/'tight'/'loose'/'veryloose') are a documented gap
%   (the kernel cannot dispatch on a variable number of input arguments).
%   No MathWorks sources were consulted.

    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single')) || ~(strcmp(class(B), 'double') || strcmp(class(B), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if numel(A) ~= numel(B)
        error('MATLAB:isapprox:SizeMismatch', 'Inputs must have the same size.');
    end

    tol = 1e-6;
    n = numel(A);
    tfv = zeros(1, n + 1);
    for k = 1:n
        ak = A(k);
        bk = B(k);
        lim = tol * max(abs(ak), abs(bk));
        if abs(ak - bk) <= lim
            tfv(1, k) = 1;
        end
    end
    tf = tfv(1, 1:n);
    if n > 1
        tf = reshape(tf, size(A));
    end
end
