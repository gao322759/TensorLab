function out = imtile(images, varargin)
%IMTILE Create a tiled image from a cell array of 2-D images.
%   OUT = imtile(IMAGES) tiles the images into a grid.  All images must
%   have the same size and class.  Name-value options: 'GridSize' (1x2)
%   and 'BorderSize' (scalar or 1x2).  Background fill is zero.
if nargin < 1
    error('MATLAB:imtile:notEnoughInputs', 'Not enough input arguments.');
end
iscellin = iscell(images);
if iscellin
    n = numel(images);
    if n < 1
        error('MATLAB:imtile:emptyInput', 'The image cell array must not be empty.');
    end
    first = cell2mat(images(1));
else
    n = 1;
    first = images;
end
sz = size(first);
if numel(sz) > 2
    error('MATLAB:imtile:unsupportedImage', 'Only 2-D images are supported.');
end
H = sz(1);
W = sz(2);
cn = class(first);
rows = round(sqrt(n));
if rows < 1
    rows = 1;
end
cols = ceil(n / rows);
br = 0;
bc = 0;
nv = numel(varargin);
k = 1;
while k <= nv
    name = cell2mat(varargin(k));
    if k + 1 > nv
        error('MATLAB:imtile:invalidParam', 'Parameter values must be specified in pairs.');
    end
    val = cell2mat(varargin(k+1));
    if strcmpi(name, 'GridSize')
        rows = val(1);
        cols = val(2);
    elseif strcmpi(name, 'BorderSize')
        if numel(val) == 1
            br = val;
            bc = val;
        else
            br = val(1);
            bc = val(2);
        end
    else
        error('MATLAB:imtile:invalidParam', 'Invalid parameter name.');
    end
    k = k + 2;
end
th = H + 2*br;
tw = W + 2*bc;
out = zeros(rows*th, cols*tw, cn);
for idx = 1:n
    r = floor((idx - 1) / cols);
    c = mod(idx - 1, cols);
    if r < rows
        if iscellin
            I = cell2mat(images(idx));
        else
            I = first;
        end
        s2 = size(I);
        if s2(1) ~= H || s2(2) ~= W
            error('MATLAB:imtile:sizeMismatch', 'All images must have the same size (resizing is not supported).');
        end
        if ~strcmp(class(I), cn)
            error('MATLAB:imtile:classMismatch', 'All images must have the same class (conversion is not supported).');
        end
        r0 = r*th + br + 1;
        c0 = c*tw + bc + 1;
        out(r0:(r0+H-1), c0:(c0+W-1)) = I;
    end
end
end
