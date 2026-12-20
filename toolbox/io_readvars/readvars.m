function varargout = readvars(filename, varargin)
%READVARS Read variables from a delimited text file.
%   [A,B,...] = readvars(FILENAME) returns one output per column.  Leading
%   non-numeric header lines are skipped.  Numeric columns are returned as
%   double column vectors, text columns as cell arrays of char.
if nargin < 1
    error('MATLAB:narginchk:notEnoughInputs', 'Not enough input arguments.');
end
fid = fopen(filename, 'r');
if fid < 0
    error('MATLAB:textio:textio:FileNotFound', 'Unable to open file.');
end
raw = char(fileread(filename));
fclose(fid);
lines = regexp(raw, '\r?\n', 'split');
nl = numel(lines);
sep_comma = 0;
for li = 1:nl
    t = char(lines{li});
    if ~isempty(t)
        hits = regexp(t, ',');
        if ~isempty(hits)
            sep_comma = 1;
        end
        break;
    end
end
tokens = cell(1, 20000);
row_begin = zeros(1, 5000);
row_n = zeros(1, 5000);
nrows = 0;
ntok = 0;
for li = 1:nl
    t = char(lines{li});
    if ~isempty(t)
        if sep_comma
            pieces = strsplit(t, ',');
        else
            pieces = regexp(t, '\s+', 'split');
        end
        cnt = 0;
        for pi = 1:numel(pieces)
            p = char(pieces{pi});
            if ~isempty(p)
                ntok = ntok + 1;
                if cnt == 0
                    row_begin(nrows + 1) = ntok;
                end
                tokens{ntok} = p;
                cnt = cnt + 1;
            end
        end
        if cnt > 0
            nrows = nrows + 1;
            row_n(nrows) = cnt;
        end
    end
end
hdr = 0;
while hdr < nrows
    first_idx = row_begin(hdr + 1);
    v = str2double(char(tokens{first_idx}));
    if isnan(v)
        hdr = hdr + 1;
    else
        break;
    end
end
ndata = nrows - hdr;
nout = nargout;
if nout < 1
    nout = 1;
end
if ndata < 1
    for k = 1:nout
        varargout{k} = zeros(0, 1);
    end
    return;
end
ncol = row_n(hdr + 1);
if nout > ncol
    error('MATLAB:readvars:TooManyOutputs', 'Too many output arguments.');
end
for j = 1:nout
    isnum = 1;
    for r = 1:ndata
        idx = row_begin(hdr + r) + (j - 1);
        v = str2double(char(tokens{idx}));
        if isnan(v)
            isnum = 0;
        end
    end
    if isnum
        col = zeros(ndata, 1);
        for r = 1:ndata
            idx = row_begin(hdr + r) + (j - 1);
            col(r) = str2double(char(tokens{idx}));
        end
        varargout{j} = col;
    else
        c = cell(ndata, 1);
        for r = 1:ndata
            idx = row_begin(hdr + r) + (j - 1);
            c{r} = char(tokens{idx});
        end
        varargout{j} = c;
    end
end
end
