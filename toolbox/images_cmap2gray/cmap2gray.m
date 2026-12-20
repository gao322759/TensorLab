function out = cmap2gray(map)
%CMAP2GRAY Convert an RGB colormap to a grayscale colormap.
%   OUT = CMAP2GRAY(MAP) converts the m-by-3 RGB colormap MAP to an
%   m-by-3 grayscale colormap using the standard luminance weights.
if ~strcmp(class(map), 'double')
    error('cmap2gray:invalidType', ...
        'cmap2gray: colormap must be double precision');
end
[m, n] = size(map);
if n ~= 3
    error('cmap2gray:invalidSizeForColormap', ...
        'cmap2gray: colormap must be an m-by-3 matrix');
end
g = 0.29893602129377539 * map(:, 1) + 0.58704307445112136 * map(:, 2) ...
    + 0.11402090425510331 * map(:, 3);
out = g * [1 1 1];
end
