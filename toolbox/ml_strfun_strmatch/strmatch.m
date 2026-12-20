function k = strmatch(key, strs, type)
%STRMATCH Find possible matches for a string (legacy).
%   K = STRMATCH(KEY,STRS) returns the indices of the rows of the cell array
%   STRS that begin with KEY.  K = STRMATCH(KEY,STRS,'exact') returns only
%   exact matches.
%
%   Clean-room implementation of the documented legacy semantics.

    arguments
        key
        strs
        type = ''
    end

    if ~strcmp(class(strs), 'cell')
        error('MATLAB:strmatch:invalidInput', 'STRS must be a cell array of character vectors.');
    end
    n = numel(strs);
    hits = zeros(n, 1);
    m = 0;
    for i = 1:n
        cand = char(strs(i));
        ok = false;
        if strcmp(type, 'exact')
            ok = strcmp(cand, key);
        else
            if numel(cand) >= numel(key)
                ok = strncmp(cand, key, numel(key));
            end
        end
        if ok
            m = m + 1;
            hits(m) = i;
        end
    end
    if m == 0
        k = zeros(0, 1);
    elseif m == 1
        k = hits(1);
    else
        k = zeros(m, 1);
        for i = 1:m
            k(i) = hits(i);
        end
    end
end
