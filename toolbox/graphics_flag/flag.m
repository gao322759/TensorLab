function c = flag(m)
%FLAG Flag colormap.
%   FLAG(M) returns an M-by-3 matrix cycling through red, white, blue and
%   black.

if nargin < 1
    m = 64;
end
if nargin > 1
    error('MATLAB:flag:TooManyInputs', 'Too many input arguments.');
end
if numel(m) ~= 1
    error('MATLAB:flag:InvalidSize', 'M must be a scalar.');
end
if m <= 0
    c = zeros(0, 3);
    return;
end
base = zeros(4, 3);
base(1, 1) = 1;
base(2, 1) = 1;
base(2, 2) = 1;
base(2, 3) = 1;
base(3, 3) = 1;
c = zeros(m, 3);
for k = 1:m
    c(k, :) = base(mod(k - 1, 4) + 1, :);
end
end
