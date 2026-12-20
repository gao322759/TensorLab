function [x, map] = frame2im(fr)
%FRAME2IM Convert movie frame struct to image.
%   [X, MAP] = FRAME2IM(FR) returns the frame cdata as X and its colormap as
%   MAP.

if nargin < 1
    error('MATLAB:frame2im:notEnoughInputs', 'Not enough input arguments.');
end
if nargin > 1
    error('MATLAB:frame2im:TooManyInputs', 'Too many input arguments.');
end
x = fr.cdata;
map = fr.colormap;
end
