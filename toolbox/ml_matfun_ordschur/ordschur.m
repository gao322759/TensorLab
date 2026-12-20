function [US, TS, flag] = ordschur(U, T, arg)
%ORDSCHUR Reorder eigenvalues in a Schur decomposition.
%   [US,TS] = ORDSCHUR(U,T,SELECT) reorders the Schur decomposition
%   T = U'*A*U produced by SCHUR so that the eigenvalues selected by the
%   logical vector SELECT appear in the leading diagonal block, preserving the
%   relative order of the selected and of the unselected eigenvalues.
%   [US,TS] = ORDSCHUR(U,T,KEYWORD) selects by region: 'lhp' (real part
%   negative), 'rhp' (real part positive), 'udi' (inside the unit disk),
%   'udo' (outside the unit disk).
%   [US,TS] = ORDSCHUR(U,T,CLUSTERS) groups the eigenvalues by the cluster
%   labels in the integer vector CLUSTERS (one label per eigenvalue), keeping
%   equal labels contiguous and labels in increasing order.
%   [US,TS,FLAG] = ORDSCHUR(...) also returns FLAG = true on success.
%
%   Method: adjacent diagonal blocks are exchanged with unitary 2-by-2
%   similarities built from the eigenvector of the block that must move up
%   (the vector v with T*v = lambda*v maps to e1 under the new basis), and
%   then a stable bubble pass moves the selected eigenvalues to the front.
%   Real Schur forms containing 2-by-2 blocks are first converted to complex
%   triangular form with the same elementary transformation.
%
%   Reference: J. J. Dongarra, S. Hammarling and D. C. Sorensen, "Block
%   reduction of the generalized eigenvalue problem", in Computing Methods in
%   Applied Sciences and Engineering VI (1986); Z. Bai and J. W. Demmel, "On
%   swapping adjacent diagonal blocks in the real Schur form", ACM Trans.
%   Math. Software 19 (1993), 201-232; G. H. Golub and C. F. Van Loan,
%   "Matrix Computations", 4th ed., sec. 7.6.2.
%
%   Difference from MATLAB: when the input Schur form contains a 2-by-2
%   complex conjugate block the reordered factors are returned in complex
%   triangular form (TS complex, US complex), while MATLAB returns a real
%   quasitriangular pair.  Both satisfy A = US*TS*US' with the same eigenvalue
%   order.

    [n, n2] = size(T);
    if n ~= n2
        error('MATLAB:ordschur:notSquare', 'T must be square.');
    end
    [nu, nu2] = size(U);
    if nu ~= n || nu2 ~= n
        error('MATLAB:ordschur:UnotSquare', ...
              'U must be square and of the same size as T.');
    end
    if n == 0
        US = U; TS = T; flag = 1;
        return
    end
    TS = T;
    US = U;
    % ---- 1) split real 2-by-2 blocks into complex 1-by-1 blocks
    i = 1;
    while i < n
        if abs(TS(i + 1, i)) > 0
            a = TS(i, i);
            b = TS(i, i + 1);
            c = TS(i + 1, i);
            d = TS(i + 1, i + 1);
            disc = sqrt(((a - d) / 2)^2 + b * c);
            lam = (a + d) / 2 + disc;
            if imag(lam) < 0
                lam = (a + d) / 2 - disc;
            end
            [TS, US] = ordschur_swap(TS, US, i, lam);
        end
        i = i + 1;
    end
    % ---- 2) build the selection mask
    e = diag(TS);
    sel = zeros(n, 1);
    if isnumeric(arg) || islogical(arg)
        if numel(arg) ~= n
            error('MATLAB:ordschur:vectorLengthMustMatchNumOfEigValues', ...
                  'The selector vector must have one entry per eigenvalue.');
        end
        if islogical(arg)
            sel = double(reshape(arg, n, 1));
        else
            cl = reshape(arg, n, 1);
            if ~isreal(cl)
                error('MATLAB:ordschur:invalidClusters', ...
                      'Cluster labels must be positive integers.');
            end
            for k = 1:n
                if cl(k) < 1 || cl(k) ~= round(cl(k))
                    error('MATLAB:ordschur:invalidClusters', ...
                          'Cluster labels must be positive integers.');
                end
            end
            % stable selection sort on the cluster labels
            for k = 1:n - 1
                jmin = k;
                for j = k + 1:n
                    if cl(j) < cl(jmin)
                        jmin = j;
                    end
                end
                while jmin > k
                    [TS, US] = ordschur_swap(TS, US, jmin - 1, TS(jmin, jmin));
                    tmp = cl(jmin - 1);
                    cl(jmin - 1) = cl(jmin);
                    cl(jmin) = tmp;
                    jmin = jmin - 1;
                end
            end
            sel = zeros(n, 1);
        end
    else
        if strcmp(arg, 'lhp')
            sel = real(e) < 0;
        elseif strcmp(arg, 'rhp')
            sel = real(e) > 0;
        elseif strcmp(arg, 'udi')
            sel = abs(e) < 1;
        elseif strcmp(arg, 'udo')
            sel = abs(e) > 1;
        else
            error('MATLAB:ordschur:unknownKeyword', ...
                  'Unknown region keyword %s.', arg);
        end
        sel = double(sel);
    end
    % ---- 3) stable partition: selected eigenvalues move to the front
    if n >= 2
        for pass = 1:n - 1
            for k = n - 1:-1:pass
                if sel(k) == 0 && sel(k + 1) == 1
                    [TS, US] = ordschur_swap(TS, US, k, TS(k + 1, k + 1));
                    tmp = sel(k);
                    sel(k) = sel(k + 1);
                    sel(k + 1) = tmp;
                end
            end
        end
    end
    flag = 1;
end

function [T, U] = ordschur_swap(T, U, i, lam)
%ORDSCHUR_SWAP Exchange the diagonal entry i+1 of T with the entry above it.
%   The unitary W with first column v/||v||, v an eigenvector of the 2-by-2
%   block T(i:i+1,i:i+1) for the eigenvalue LAM, transforms the block to
%   triangular form with LAM first: T <- W'*T*W, U <- U*W.
    a = T(i, i);
    b = T(i, i + 1);
    v = [b; lam - a];
    nv = norm(v);
    if nv == 0
        return
    end
    v = v / nv;
    W = zeros(2, 2);
    W(1, 1) = v(1);
    W(2, 1) = v(2);
    W(1, 2) = -conj(v(2));
    W(2, 2) = conj(v(1));
    T(:, i:i + 1) = T(:, i:i + 1) * W;
    rows = T(i:i + 1, :);
    rows = W' * rows;
    T(i:i + 1, :) = rows;
    U(:, i:i + 1) = U(:, i:i + 1) * W;
    T(i + 1, i) = 0;
end
