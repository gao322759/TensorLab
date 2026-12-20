function B = fillmissing2(A, method)
%FILLMISSING2 Fill missing entries in a 2-D array.
%   B = FILLMISSING2(A, METHOD) replaces NaN entries of A using scattered
%   linear interpolation over the known points (equivalent to griddata).
%   Entries outside the convex hull of the known points stay NaN, matching
%   MATLAB R2026a, which uses triangulation-based interpolation internally.
%
%   Documented gaps: only METHOD = 'linear' is implemented; 'nearest',
%   'natural', 'cubic', 'v4', 'movmean' and 'movmedian' are not supported.

if nargin < 2
    error('MATLAB:fillmissing2:minrhs', 'Not enough input arguments.');
end
if nargin > 2
    error('MATLAB:fillmissing2:TooManyInputs', 'Too many input arguments.');
end
if ~ischar(method)
    error('MATLAB:fillmissing2:MethodInvalid', 'Fill method must be a character vector.');
end
if ~strcmp(method, 'linear')
    error('MATLAB:fillmissing2:MethodInvalid', ...
        'Fill method must be ''nearest'', ''linear'', ''natural'', ''cubic'', ''v4'', ''movmean'', or ''movmedian''.');
end

B = A;
mask = isnan(A);
missing = sum(sum(double(mask)));
if missing == 0
    return;
end

[query_i, query_j] = find(mask);
[known_i, known_j] = find(~mask);
known_v = A(~mask);

if numel(known_v) < 3
    values = zeros(numel(query_i), 1);
    for k = 1:numel(values)
        values(k) = NaN;
    end
else
    values = griddata(known_i, known_j, known_v, query_i, query_j);
end

B(mask) = values;
end
