function H = hadamard(n)
%HADAMARD Hadamard matrix.
%   H = HADAMARD(N) returns an N-by-N Hadamard matrix with entries +1 and
%   -1 and rows mutually orthogonal. Constructed by the Sylvester method
%   (repeated Kronecker product with [1 1; 1 -1]) for N = 1, 2, 4, 8, ...
%
%   Algorithm (clean-room): Sylvester construction, standard textbook
%   (Hadamard matrices, see e.g. Horadam). No MathWorks sources were
%   consulted. Orders that are multiples of 4 but not powers of two (12,
%   20, ...) require Paley/Williamson constructions and are not supported.
%
%   See also HANKEL, MAGIC.

    if ~(strcmp(class(n), 'double') || strcmp(class(n), 'single'))
        error('MATLAB:hadamard:InvalidInput', 'Order N must be double.');
    end
    if ~(isscalar(n) && n == floor(n) && n >= 1)
        error('MATLAB:hadamard:InvalidInput', 'Order N must be 1, 2, or a positive multiple of 4.');
    end
    H = [1];
    while size(H, 1) < n
        H = [H H; H -H];
    end
    if size(H, 1) > n
        error('MATLAB:hadamard:InvalidInput', 'Only power-of-two orders are supported for N > 2.');
    end
end
