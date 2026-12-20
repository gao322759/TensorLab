function H = invhilb(n)
    if ~isscalar(n)
        error('MATLAB:colon:operandsNotRealScalar', 'Colon operands must be real scalars.');
    end
    if n == 1
        H = 1;
        return;
    end
    H = zeros(n, n);
    i = 1;
    while i <= n
        j = 1;
        while j <= n
            H(i, j) = (-1)^(i+j) * (i + j - 1) * nchoosek(n + i - 1, n - j) * nchoosek(n + j - 1, n - i) * nchoosek(i + j - 2, i - 1)^2;
            j = j + 1;
        end
        i = i + 1;
    end
end
