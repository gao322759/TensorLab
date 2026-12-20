function varargout = textread(filename, format, varargin)
%TEXTREAD Read formatted data from a text file (legacy interface).
%   [A,B,...] = TEXTREAD(FILENAME, FORMAT) reads numeric and string columns
%   described by the whitespace-separated FORMAT specifiers ('%f', '%d',
%   '%u', '%s'). A numeric scalar argument after FORMAT limits the number of
%   rows; the name-value options 'delimiter' and 'headerlines' are supported.
%
%   Documented gaps: literal text inside FORMAT, '%c'/width specifiers,
%   'whitespace', 'emptyvalue' and 'commentstyle' options.

if nargin < 2
    error('MATLAB:narginchk:notEnoughInputs', 'Not enough input arguments.');
end

maxrows = -1;
headerlines = 0;
separator = char([]);

k = 1;
if numel(varargin) >= 1 && numel(varargin{1}) == 1 && ~ischar(varargin{1})
    maxrows = varargin{1};
    k = 2;
end
while k + 1 <= numel(varargin)
    option_name = varargin{k};
    option_value = varargin{k + 1};
    if strcmp(option_name, 'delimiter')
        separator = option_value;
    elseif strcmp(option_name, 'headerlines')
        headerlines = option_value;
    else
        error('MATLAB:textread:InvalidParameter', 'Unknown parameter name.');
    end
    k = k + 2;
end

specs = strsplit(format);
nspec = numel(specs);
if nspec < 1
    error('MATLAB:textread:InvalidFormat', 'FORMAT must contain at least one specifier.');
end
is_text = zeros(1, nspec);
for si = 1:nspec
    spec_text = char(specs{si});
    if strcmp(spec_text, '%s')
        is_text(si) = 1;
    elseif strcmp(spec_text, '%c')
        error('MATLAB:textread:UnsupportedFormat', 'The %c conversion is not supported.');
    end
end

fid = fopen(filename, 'r');
if fid < 0
    error('MATLAB:textread:FileNotFound', 'The file was not found.');
end
raw_text = char(fileread(filename));
fclose(fid);

% Flatten every field of every line into one token stream; rows are formed by
% grouping nspec consecutive tokens (MATLAB treats newlines as whitespace).
token_list = cell(1, 0);
line_list = regexp(raw_text, '\r?\n', 'split');
ntok = 0;
for li = 1:numel(line_list)
    if li > headerlines
        row_text = char(line_list{li});
        if ~isempty(row_text)
            if isempty(separator)
                piece_list = regexp(row_text, '\s+', 'split');
            else
                piece_list = strsplit(row_text, separator);
            end
            for pi = 1:numel(piece_list)
                piece_text = char(piece_list{pi});
                if ~isempty(piece_text)
                    ntok = ntok + 1;
                    token_list{ntok} = piece_text;
                end
            end
        end
    end
end

nrows = floor(ntok / nspec);
if maxrows >= 0 && nrows > maxrows
    nrows = maxrows;
end
numeric_matrix = zeros(nrows, nspec);
text_columns = cell(1, nspec);
for si = 1:nspec
    text_columns{si} = cell(1, nrows);
end
for ri = 1:nrows
    for si = 1:nspec
        value_text = token_list{(ri - 1) * nspec + si};
        if is_text(si)
            text_columns{si}{ri} = value_text;
        else
            numeric_matrix(ri, si) = str2double(value_text);
        end
    end
end

for si = 1:nspec
    if is_text(si)
        varargout{si} = text_columns{si};
    else
        varargout{si} = numeric_matrix(:, si);
    end
end
end
