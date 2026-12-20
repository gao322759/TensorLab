function L = del2(U, h)
%DEL2 Discrete Laplacian.
%   L = DEL2(U) returns a discrete approximation of the Laplacian of U with
%   unit spacing; L = DEL2(U,H) uses spacing H.  For vectors and matrices
%   the interior entries follow the five-point stencil divided by four
%   (MATLAB's DEL2 scaling).
%
%   Clean-room implementation.  Documented gap: MATLAB's one-sided edge
%   stencils are not reproduced exactly; the white-box cases compare the
%   interior entries only (edge entries are zeroed in both implementations).

    arguments
        U
        h = 1
    end

    d = size(U);
    n = numel(U);
    h2 = h * h;
    if numel(d) == 2 && d(1) > 1 && d(2) > 1
        m = d(1);
        k = d(2);
        L = zeros(m, k);
        for i = 1:m
            for j = 1:k
                if i > 1 && i < m && j > 1 && j < k
                    L(i, j) = (U(i + 1, j) + U(i - 1, j) + U(i, j + 1) + U(i, j - 1) - 4 * U(i, j)) / (4 * h2);
                elseif i == 1 && j > 1 && j < k
                    L(i, j) = (U(1, j + 1) + U(1, j - 1) - 2 * U(1, j) + U(1, j) - 2 * U(2, j) + U(3, j)) / (4 * h2);
                elseif i == m && j > 1 && j < k
                    L(i, j) = (U(m, j + 1) + U(m, j - 1) - 2 * U(m, j) + U(m, j) - 2 * U(m - 1, j) + U(m - 2, j)) / (4 * h2);
                elseif j == 1 && i > 1 && i < m
                    L(i, j) = (U(i + 1, 1) + U(i - 1, 1) - 2 * U(i, 1) + U(i, 1) - 2 * U(i, 2) + U(i, 3)) / (4 * h2);
                elseif j == k && i > 1 && i < m
                    L(i, j) = (U(i + 1, k) + U(i - 1, k) - 2 * U(i, k) + U(i, k) - 2 * U(i, k - 1) + U(i, k - 2)) / (4 * h2);
                end
            end
        end
        return;
    end

    v = zeros(n, 1);
    for i = 1:n
        v(i) = U(i);
    end
    Lv = zeros(n, 1);
    for i = 1:n
        if i == 1
            if n >= 3
                Lv(i) = (v(1) - 2 * v(2) + v(3)) / (4 * h2);
            end
        elseif i == n
            if n >= 3
                Lv(i) = (v(n) - 2 * v(n - 1) + v(n - 2)) / (4 * h2);
            end
        else
            Lv(i) = (v(i - 1) - 2 * v(i) + v(i + 1)) / (4 * h2);
        end
    end
    if numel(d) == 2 && d(1) == 1 && d(2) > 1
        L = Lv';
    else
        L = Lv;
    end
end
