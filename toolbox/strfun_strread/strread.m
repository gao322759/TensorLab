function varargout = strread(text, format, varargin)
%STRREAD Read formatted data from a character vector (legacy interface).
%   [A,B,...] = STRREAD(TEXT, FORMAT) parses numeric and string columns from
%   TEXT using whitespace-separated FORMAT specifiers ('%f', '%d', '%u',
%   '%s'). The number of outputs must match the number of specifiers. The
%   name-value option 'delimiter' selects a field separator.
%
%   Documented gaps: literal text inside FORMAT, '%c'/width specifiers and
%   the 'whitespace'/'expchars'/'commentstyle'/'bufsize' options.

if nargin < 2
    error('MATLAB:narginchk:notEnoughInputs', 'Not enough input arguments.');
end

delimiter = char([]);
k = 1;
while k + 1 <= numel(varargin)
    name = varargin{k};
    value = varargin{k + 1};
    if strcmp(name, 'delimiter')
        delimiter = value;
    else
        error('MATLAB:strread:InvalidParameter', 'Unknown parameter name.');
    end
    k = k + 2;
end

tokens = strsplit(format);
nspec = numel(tokens);
if nargout ~= nspec
    error('MATLAB:strread:BadOutputCount', ...
        'The number of outputs must match the number of input fields.');
end
is_string = zeros(1, nspec);
for index = 1:nspec
    spec = char(tokens{index});
    if strcmp(spec, '%s')
        is_string(index) = 1;
    elseif strcmp(spec, '%c')
        error('MATLAB:strread:UnsupportedFormat', 'The %c conversion is not supported.');
    end
end

% Flatten every field into a single token stream, then group by nspec.
fields = cell(1, 0);
lines = regexp(char(text), '\r?\n', 'split');
count = 0;
for line_index = 1:numel(lines)
    line = char(lines{line_index});
    if ~isempty(line)
        if isempty(delimiter)
            parts = regexp(line, '\s+', 'split');
        else
            parts = strsplit(line, delimiter);
        end
        for part_index = 1:numel(parts)
            field = char(parts{part_index});
            if ~isempty(field)
                count = count + 1;
                fields{count} = field;
            end
        end
    end
end

nrows = floor(count / nspec);
numeric_matrix = zeros(nrows, nspec);
string_columns = cell(1, nspec);
for index = 1:nspec
    string_columns{index} = cell(1, nrows);
end
for row = 1:nrows
    for index = 1:nspec
        field = fields{(row - 1) * nspec + index};
        if is_string(index)
            string_columns{index}{row} = field;
        else
            numeric_matrix(row, index) = str2double(field);
        end
    end
end

for index = 1:nspec
    if is_string(index)
        varargout{index} = string_columns{index};
    else
        varargout{index} = numeric_matrix(:, index);
    end
end
end
