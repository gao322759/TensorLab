function G = numgrid(region, n)
%NUMGRID Number the grid points in a two-dimensional region.
%   G = NUMGRID(R,N) numbers the points of an N-by-N grid on the square
%   -1 <= x <= 1, -1 <= y <= 1 that lie in the subregion selected by the
%   character R, scanning the points in column-major order (the points of
%   the first column top to bottom, then the second column, and so on).
%   The regions are
%      'S'  the open square                       |x| < 1, |y| < 1
%      'N'  the same points in nested dissection order
%      'L'  the L-shaped part of the square       |x| < 1, |y| < 1, (y < 0 or x > 0)
%      'C'  the L shape completed by the part of the missing quadrant that
%           lies outside the quarter circle of radius 1 centred at (-1,1)
%      'D'  the unit disc                         x^2 + y^2 < 1
%      'A'  the annulus                           1/3 < x^2 + y^2 < 1
%      'B'  the exterior of the butterfly curve   r < -(sin(2t) + 0.2 sin(8t))
%      'H'  a heart-shaped cardioid
%   Points outside the region are zero, so DELSQ(NUMGRID(R,N)) is the
%   five-point discrete Laplacian on that region.
%
%   Algorithm (clean-room): the region membership is evaluated from the
%   analytic description of each region listed above; the column-major
%   numbering is the standard compressed grid numbering used by finite
%   difference demos, and the 'N' ordering is the recursive nested
%   dissection of A. George and J. W. H. Liu, "Computer Solution of Large
%   Sparse Positive Definite Systems", Prentice-Hall 1981, chapter 4
%   (bisect, order both halves, number the separator last).  The region
%   boundaries were measured black-box against R2026a.  No MathWorks
%   sources were consulted.
%
%   See also NESTED, DELSQ.

arguments
    region
    n
end

if ~isnumeric(n)
    error('MATLAB:numgrid:InvalidNumberPoints', 'Invalid number of points.');
end
if numel(n) ~= 1 || n ~= fix(n)
    error('MATLAB:NonIntegerInput', 'Size input must be integers.');
end
if n < 1
    error('MATLAB:numgrid:InvalidNumberPoints', 'Invalid number of points.');
end
if ~strcmp(region, 'S') && ~strcmp(region, 'N') && ~strcmp(region, 'L') && ...
        ~strcmp(region, 'C') && ~strcmp(region, 'D') && ~strcmp(region, 'A') && ...
        ~strcmp(region, 'B') && ~strcmp(region, 'H')
    error('MATLAB:numgrid:InvalidRegionType', 'Invalid region type.');
end
if strcmp(region, 'N')
    G = numgrid_nested(n);
    return;
end
if n == 1
    error('MATLAB:numgrid:InvalidNumberPoints', 'Invalid number of points.');
end

G = zeros(n, n);
h = 2 / (n - 1);
cnt = 0;
j = 1;
while j <= n
    x = -1 + h * (j - 1);
    i = 1;
    while i <= n
        y = -1 + h * (i - 1);
        if numgrid_inside(region, x, y)
            cnt = cnt + 1;
            G(i, j) = cnt;
        end
        i = i + 1;
    end
    j = j + 1;
end

end

function tf = numgrid_inside(region, x, y)
%NUMGRID_INSIDE Membership test for the analytic region boundaries.
if abs(x) >= 1 || abs(y) >= 1
    tf = 0;
    return;
end
r2 = x * x + y * y;
if strcmp(region, 'S')
    tf = 1;
elseif strcmp(region, 'L')
    if y < 0 || x > 0
        tf = 1;
    else
        tf = 0;
    end
elseif strcmp(region, 'C')
    % The L shape plus the part of the missing quadrant outside the
    % quarter circle of radius one centred at (-1,1).
    if y < 0 || x > 0
        tf = 1;
    else
        d = (x + 1) * (x + 1) + (y - 1) * (y - 1);
        tf = d > 1;
    end
elseif strcmp(region, 'D')
    tf = r2 < 1;
elseif strcmp(region, 'A')
    tf = r2 < 1 && r2 > 1 / 3;
elseif strcmp(region, 'B')
    t = atan2(y, x);
    tf = sqrt(r2) >= -(sin(2 * t) + 0.2 * sin(8 * t));
else
    % 'H': heart-shaped cardioid (boundary fitted to the measured region).
    u = x / 1.6;
    v = y - 0.18;
    r = sqrt(u * u + v * v);
    t = atan2(v, u);
    tf = r <= 0.48 * (1 - sin(t));
end
end

function G = numgrid_nested(n)
%NUMGRID_NESTED Nested dissection numbering of the n-by-n square.
G = zeros(n, n);
if n <= 1
    return;
end
if n >= 3
    G = numgrid_fill(G, 2, n - 1, 2, n - 1, 0);
end
end

function [G, cnt] = numgrid_fill(G, r1, r2, c1, c2, cnt)
%NUMGRID_FILL Recursive bisection: halves first, separator last.
if r1 > r2 || c1 > c2
    return;
end
if r1 == r2 && c1 == c2
    cnt = cnt + 1;
    G(r1, c1) = cnt;
    return;
end
if c1 == c2
    i = r1;
    while i <= r2
        cnt = cnt + 1;
        G(i, c1) = cnt;
        i = i + 1;
    end
    return;
end
if r1 == r2
    j = c1;
    while j <= c2
        cnt = cnt + 1;
        G(r1, j) = cnt;
        j = j + 1;
    end
    return;
end
nr = r2 - r1 + 1;
nc = c2 - c1 + 1;
if nc >= nr
    mid = c1 + ceil(nc / 2) - 1;
    [G, cnt] = numgrid_fill(G, r1, r2, c1, mid - 1, cnt);
    [G, cnt] = numgrid_fill(G, r1, r2, mid + 1, c2, cnt);
    i = r1;
    while i <= r2
        cnt = cnt + 1;
        G(i, mid) = cnt;
        i = i + 1;
    end
else
    mid = r1 + ceil(nr / 2) - 1;
    [G, cnt] = numgrid_fill(G, r1, mid - 1, c1, c2, cnt);
    [G, cnt] = numgrid_fill(G, mid + 1, r2, c1, c2, cnt);
    j = c1;
    while j <= c2
        cnt = cnt + 1;
        G(mid, j) = cnt;
        j = j + 1;
    end
end
end
