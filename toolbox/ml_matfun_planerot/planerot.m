function [G, y] = planerot(x)
%PLANEROT Givens plane rotation.
%   [G,y] = PLANEROT(x) returns the Givens rotation G = [c -s; s c] and the
%   vector y = G'*x = [norm(x); 0] for a two-element column vector x.
%   G is unitary, G'*G = I, and G*y = x.
%
%   Method: with r = norm(x) and c = x(1)/r, s = x(2)/r the rotation
%   satisfies conj(c)*x(2) - conj(s)*x(1) = 0, so the second component of
%   G'*x vanishes and the first one is (|x(1)|^2+|x(2)|^2)/r = r.  The norm is
%   computed with a scaling factor so that it cannot overflow.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th
%   ed., Johns Hopkins University Press, 2013, sec. 5.1.8 (Givens rotations).
%
%   Difference from MATLAB: the input must be a 2-element column vector, as in
%   MATLAB; a row vector raises MATLAB:planerot:InputSizeInvalid.

    arguments
        x
    end
    if size(x, 1) ~= 2 || size(x, 2) ~= 1
        error('MATLAB:planerot:InputSizeInvalid', ...
              'First input must be a 2-element column vector.');
    end
    a = x(1);
    b = x(2);
    mx = abs(a);
    if abs(b) > mx
        mx = abs(b);
    end
    r = 0;
    if mx > 0
        r = mx * sqrt((abs(a) / mx) ^ 2 + (abs(b) / mx) ^ 2);
    end
    if r == 0
        G = eye(2);
        y = [0; 0];
    else
        c = a / r;
        s = b / r;
        G = zeros(2, 2) + 0i;
        G(1, 1) = conj(c);
        G(1, 2) = s;
        G(2, 1) = -s;
        G(2, 2) = c;
        y = zeros(2, 1) + 0i;
        y(1) = r;
        y(2) = 0;
        if isreal(c) && isreal(s)
            G = real(G);
            y = real(y);
        end
    end
end
