function pp = pwch(x, y, d)
%PWCH Piecewise cubic Hermite interpolating polynomial.
%   PP = PWCH(X,Y,D) builds a piecewise cubic Hermite polynomial through the
%   points (X,Y) with derivatives D at the nodes.
%
%   Clean-room implementation of the standard cubic Hermite construction
%   (Birkhoff & Priver, Hermite Interpolation, 1967), stored through MKPP.

    n = numel(x);
    if numel(y) ~= n || numel(d) ~= n
        error('MATLAB:pwch:sizeMismatch', 'X, Y and D must have the same number of elements.');
    end
    if n < 2
        error('MATLAB:pwch:notEnoughPoints', 'At least two data points are required.');
    end

    coefs = zeros(n - 1, 4);
    for i = 1:n - 1
        h = x(i + 1) - x(i);
        if h == 0
            error('MATLAB:pwch:duplicateBreak', 'Abscissae must be distinct.');
        end
        delta = (y(i + 1) - y(i)) / h;
        coefs(i, 1) = (d(i) + d(i + 1) - 2 * delta) / (h * h);
        coefs(i, 2) = (3 * delta - 2 * d(i) - d(i + 1)) / h;
        coefs(i, 3) = d(i);
        coefs(i, 4) = y(i);
    end
    pp = mkpp(x, coefs);
end
