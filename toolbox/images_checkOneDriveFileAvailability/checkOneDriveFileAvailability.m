function tf = checkOneDriveFileAvailability(p)
%CHECKONEDRIVEFILEAVAILABILITY True when the input names an existing file.
%   Non-text input returns false (logical scalar).
if nargin < 1
    error('MATLAB:narginchk:notEnoughInputs', 'Not enough input arguments.');
end
if ~ischar(p)
    tf = false;
    return;
end
tf = isfile(p);
end
