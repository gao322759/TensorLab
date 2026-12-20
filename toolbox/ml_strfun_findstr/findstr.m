function k = findstr(str1, str2)
%FINDSTR Find one string within another (legacy).
%   K = FINDSTR(STR1,STR2) returns the starting indices of the shorter input
%   inside the longer one, including overlapping occurrences.  K is a row
%   vector; K is empty when there is no match.
%
%   Clean-room implementation of the documented legacy semantics.

    a = double(str1);
    b = double(str2);
    na = numel(a);
    nb = numel(b);
    hits = zeros(1, na + nb + 1);
    nk = 0;

    if na == 0 || nb == 0
        k = zeros(1, 0);
        return;
    end

    if na <= nb
        ub = nb - na + 1;
        for i = 1:ub
            ok = true;
            for j = 1:na
                if b(i + j - 1) ~= a(j)
                    ok = false;
                end
            end
            if ok
                nk = nk + 1;
                hits(nk) = i;
            end
        end
    else
        ub = na - nb + 1;
        for i = 1:ub
            ok = true;
            for j = 1:nb
                if a(i + j - 1) ~= b(j)
                    ok = false;
                end
            end
            if ok
                nk = nk + 1;
                hits(nk) = i;
            end
        end
    end

    if nk == 0
        k = zeros(1, 0);
    elseif nk == 1
        k = hits(1);
    else
        k = zeros(1, nk);
        for i = 1:nk
            k(i) = hits(i);
        end
    end
end
