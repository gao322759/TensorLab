function out = extract(txt, pat)
%EXTRACT Extract literal text matches from text.
%   OUT = extract(TXT,PAT) treats PAT as literal text (not a regular
%   expression) and returns the non-overlapping matches.  For char TXT the
%   result is an N-by-1 cell of char (empty 0-by-1 when there is no match).
%   For a cell array of char the result has the same size, with one match
%   per element.
if nargin < 2
    error('MATLAB:narginchk:notEnoughInputs', 'Not enough input arguments.');
end
px = regexptranslate('escape', pat);
if iscell(txt)
    sz = size(txt);
    n = numel(txt);
    counts = zeros(1, n);
    matches = cell(1, n);
    for k = 1:n
        t = char(txt(k));
        m = regexp(t, px, 'match');
        counts(k) = numel(m);
        matches{k} = m;
    end
    c0 = 0;
    if n > 0
        c0 = counts(1);
        for k = 2:n
            if counts(k) ~= c0
                error('MATLAB:string:MustHaveSameNumberOf', 'All elements must contain the same number of matches.');
            end
        end
    end
    if c0 > 1
        error('MATLAB:extract:multipleMatchesPerElementUnsupported', 'Cell input with more than one match per element is not supported.');
    end
    out = cell(sz(1), sz(2));
    if c0 == 1
        for k = 1:n
            m = matches{k};
            out{k} = char(m(1));
        end
    end
elseif ischar(txt)
    m = regexp(txt, px, 'match');
    n = numel(m);
    out = cell(n, 1);
    for k = 1:n
        out{k} = char(m(k));
    end
else
    error('MATLAB:string:MustBeCharCellArrayOrString', 'First input must be text.');
end
end
