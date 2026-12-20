function v = vectorize(expr)
%VECTORIZE Insert dots into an expression to make it vectorized.
%   V = VECTORIZE(EXPR) inserts a '.' before the multiplicative and power
%   operators (* / \ ^) and before a transpose (') when they are not already
%   preceded by a '.', so that the expression can operate element-wise.
%
%   Clean-room implementation.

    d = double(expr);
    n = numel(d);
    out = zeros(1, 2 * n);
    m = 0;
    for i = 1:n
        c = d(i);
        isop = false;
        if c == 42
            isop = true;
        elseif c == 47
            isop = true;
        elseif c == 92
            isop = true;
        elseif c == 94
            isop = true;
        elseif c == 39
            isop = true;
        end
        if isop
            dotted = false;
            if i > 1
                if d(i - 1) == 46
                    dotted = true;
                end
            end
            if ~dotted
                m = m + 1;
                out(m) = 46;
            end
        end
        m = m + 1;
        out(m) = c;
    end
    v = char(out(1:m));
end
