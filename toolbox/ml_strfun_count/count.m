function n = count(s, pat)
%COUNT Count occurrences of a pattern in text.
%   N = COUNT(S,PAT) returns the number of non-overlapping occurrences of
%   the character vector PAT in the character vector S.
%
%   Clean-room implementation.  Documented gaps: string-array inputs and
%   pattern objects are not supported.

    a = double(s);
    b = double(pat);
    na = numel(a);
    nb = numel(b);
    n = 0;
    if nb == 0
        return;
    end
    i = 1;
    limit = na - nb + 1;
    while i <= limit
        ok = true;
        for j = 1:nb
            if a(i + j - 1) ~= b(j)
                ok = false;
            end
        end
        if ok
            n = n + 1;
            i = i + nb;
        else
            i = i + 1;
        end
    end
end
