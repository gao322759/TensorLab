function c = prism(m)
%PRISM Prism colormap.
%   PRISM(M) returns an M-by-3 matrix cycling through red, orange, yellow,
%   green, blue and violet.

if nargin < 1
    m = 64;
end
if nargin > 1
    error('MATLAB:prism:TooManyInputs', 'Too many input arguments.');
end
if numel(m) ~= 1
    error('MATLAB:prism:InvalidSize', 'M must be a scalar.');
end
if m <= 0
    c = zeros(0, 3);
    return;
end
base = zeros(6, 3);
base(1, 1) = 1;
base(2, 1) = 1;
base(2, 2) = 0.5;
base(3, 1) = 1;
base(3, 2) = 1;
base(4, 2) = 1;
base(5, 3) = 1;
base(6, 1) = 2 / 3;
base(6, 3) = 1;
c = zeros(m, 3);
for k = 1:m
    c(k, :) = base(mod(k - 1, 6) + 1, :);
end
end
