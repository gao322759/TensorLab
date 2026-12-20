function out = validatestring(str, validStrings)
%VALIDATESTRING Check validity of text.
%   OUT = VALIDATESTRING(STR,VALIDSTRINGS) matches STR, case insensitively,
%   against the entries of the cell array VALIDSTRINGS.  An exact
%   (case-insensitive) match wins; otherwise the leading characters of STR
%   are matched.  When several entries match, the match is accepted only if
%   the shortest matching entry is a prefix of all the other matches (the
%   behaviour observed on MATLAB R2026a); otherwise an ambiguous-match error
%   is raised.  OUT preserves the spelling of the matched entry.
%
%   Clean-room implementation.  Documented gaps: only the two-input form is
%   supported, and VALIDSTRINGS must be a cell array of character vectors
%   (file functions cannot dispatch on a variable input count and cannot
%   hold a value with a runtime-dependent char/cell type).

    out = '';
    if ~strcmp(class(str), 'char')
        error('MATLAB:validatestring:invalidStringType', 'Input must be a character vector or a string scalar.');
    end
    if ~strcmp(class(validStrings), 'cell')
        error('MATLAB:validatestring:invalidValidStrings', 'Valid strings must be a cell array of character vectors.');
    end
    nv = numel(validStrings);
    if nv == 0
        error('MATLAB:unrecognizedStringChoice', 'No valid strings were supplied.');
    end
    n = numel(str);
    if n == 0
        error('MATLAB:unrecognizedStringChoice', 'Input does not match any valid string.');
    end

    % A single candidate turns STRCMPI/STRNCMPI into scalar logicals, which
    % the kernel cannot slice; handle that case directly.
    if nv == 1
        cand = char(validStrings(1));
        if numel(cand) >= n && strncmpi(cand, str, n)
            out = cand;
            return;
        end
        error('MATLAB:unrecognizedStringChoice', 'Input does not match any valid string.');
    end

    exact = strcmpi(validStrings, str);
    prefix = strncmpi(validStrings, str, n);
    cand = '';
    exactIdx = 0;
    count = 0;
    firstIdx = 0;
    for k = 1:nv
        if exact(k)
            exactIdx = k;
        end
        if prefix(k)
            cand = char(validStrings(k));
            if numel(cand) >= n
                count = count + 1;
                if firstIdx == 0
                    firstIdx = k;
                end
            end
        end
    end
    if exactIdx > 0
        out = char(validStrings(exactIdx));
        return;
    end
    if count == 0
        error('MATLAB:unrecognizedStringChoice', 'Input does not match any valid string.');
    end
    if count == 1
        out = char(validStrings(firstIdx));
        return;
    end
    best = '';
    bestLen = 0;
    initialized = false;
    for k = 1:nv
        if prefix(k)
            cand = char(validStrings(k));
            if numel(cand) >= n
                if ~initialized
                    best = cand;
                    bestLen = numel(cand);
                    initialized = true;
                elseif numel(cand) < bestLen
                    best = cand;
                    bestLen = numel(cand);
                end
            end
        end
    end
    prefixOfAll = true;
    for k = 1:nv
        if prefix(k)
            cand = char(validStrings(k));
            if numel(cand) >= n
                if ~(numel(cand) >= bestLen && strncmpi(cand, best, bestLen))
                    prefixOfAll = false;
                end
            end
        end
    end
    if prefixOfAll
        out = best;
    else
        error('MATLAB:ambiguousStringChoice', 'Input matches more than one valid string.');
    end
end
