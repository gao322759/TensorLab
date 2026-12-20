function fr = im2frame(x, map)
%IM2FRAME Convert image to movie frame struct.
%   FR = IM2FRAME(X, MAP) converts the indexed image X with colormap MAP to a
%   frame struct with fields cdata (uint8, zero-based indices) and colormap.
%   FR = IM2FRAME(RGB) converts a truecolor image, leaving colormap empty.
%
%   Documented gap: only indexed and truecolor numeric inputs are supported.

if nargin < 1
    error('MATLAB:im2frame:notEnoughInputs', 'Not enough input arguments.');
end
if nargin > 2
    error('MATLAB:im2frame:TooManyInputs', 'Too many input arguments.');
end

fr = struct('cdata', [], 'colormap', []);
is_uint8 = strcmp(class(x), 'uint8');

if nargin == 2
    entries = size(map, 1);
    if is_uint8
        cdata = x;
    else
        cdata = uint8(x - 1);
    end
    % Validate zero-based indices against the colormap size.
    cdata = reshape(cdata, 1, numel(cdata));
    for k = 1:numel(cdata)
        if double(cdata(k)) > entries - 1 || double(cdata(k)) < 0
            error('MATLAB:im2frame:invalidIndex', ...
                'Indexed movie data values must be valid colormap indices.');
        end
    end
    fr.cdata = reshape(cdata, size(x, 1), size(x, 2));
    fr.colormap = map;
else
    if is_uint8
        fr.cdata = x;
    else
        fr.cdata = uint8(round(255 * x));
    end
    fr.colormap = [];
end
end
