function C = compan(p)
    n = length(p) - 1;
    C = zeros(n, n);
    if n >= 1
        p = p / p(1);
        j = 1;
        while j <= n
            C(1, j) = -p(j + 1);
            j = j + 1;
        end
        i = 2;
        while i <= n
            C(i, i-1) = 1;
            i = i + 1;
        end
    end
end
