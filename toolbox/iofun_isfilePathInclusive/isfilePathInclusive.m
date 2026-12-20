function tf = isfilePathInclusive(p)
%ISFILEPATHINCLUSIVE True when the input path names an existing file.
if nargin < 1
    error('MATLAB:narginchk:notEnoughInputs', 'Not enough input arguments.');
end
tf = isfile(p);
end
