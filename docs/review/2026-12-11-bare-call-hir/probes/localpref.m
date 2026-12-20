function d = localpref(varargin)
%PREFDIR Folder that holds preferences.
%   D = PREFDIR returns the TensorLab preference folder, creating it when
%   needed. PREFDIR(1) also returns that folder (kept for compatibility with
%   numeric-argument calls). The exact location differs from MATLAB's
%   per-version preference folder (documented gap).

if nargin > 1
    error('MATLAB:prefdir:maxrhs', 'Too many input arguments.');
end
if nargin == 1
    value = varargin{1};
    if numel(value) ~= 1 || ischar(value)
        error('MATLAB:prefdir:invalidInput', ...
            'PREFDIR input must be a numeric or logical scalar.');
    end
end
d = fullfile(tempdir, 'TensorLabPrefs');
if ~isfolder(d)
    mkdir(d);
end
end
