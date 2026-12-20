function H = hankel(c, r)
    nc = length(c);
    nr = length(r);
    H = zeros(nc, nr);
    ii = 1;
    while ii <= nc
        jj = 1;
        while jj <= nr
            kk = ii + jj - 1;
            if kk <= nc
                H(ii, jj) = c(kk);
            else
                H(ii, jj) = r(kk - nc + 1);
            end
            jj = jj + 1;
        end
        ii = ii + 1;
    end
end
