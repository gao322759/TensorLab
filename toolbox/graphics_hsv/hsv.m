function c = hsv(m)
%HSV HSV colormap.
%   HSV(M) returns an M-by-3 matrix containing an HSV colormap: hue cycles
%   from red through the full wheel with full saturation and value.

if nargin < 1
    m = 64;
end
if nargin > 1
    error('MATLAB:hsv:TooManyInputs', 'Too many input arguments.');
end
if numel(m) ~= 1
    error('MATLAB:hsv:InvalidSize', 'M must be a scalar.');
end
if m <= 0
    c = zeros(0, 3);
    return;
end
wheel = zeros(m, 3);
for k = 1:m
    wheel(k, 1) = (k - 1) / m;
    wheel(k, 2) = 1;
    wheel(k, 3) = 1;
end
c = hsv2rgb(wheel);
end
