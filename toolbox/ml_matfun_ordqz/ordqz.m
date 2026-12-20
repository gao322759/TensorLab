function [AAS, BBS, QS, ZS] = ordqz(AA, BB, Q, Z, arg)
%ORDQZ Reorder eigenvalues in a QZ factorization.
%   [AAS,BBS,QS,ZS] = ORDQZ(AA,BB,Q,Z,SELECT) reorders the generalized Schur
%   decomposition AA = Q*A*Z, BB = Q*B*Z so that the eigenvalues picked out by
%   the logical vector SELECT appear on the leading diagonal of the pair
%   (AAS,BBS), preserving the relative order of the selected and of the
%   unselected eigenvalues.
%   ORDQZ(AA,BB,Q,Z,KEYWORD) selects by region: 'lhp', 'rhp', 'udi', 'udo'.
%   ORDQZ(AA,BB,Q,Z,CLUSTERS) groups the eigenvalues by the integer cluster
%   labels in CLUSTERS.
%
%   Method: adjacent diagonal blocks are exchanged with a pair of unitary
%   2-by-2 transformations (Gl from the left, Gr from the right) built from
%   the eigenvector of the pencil for the eigenvalue that has to move up.
%   Real 2-by-2 blocks are split into complex 1-by-1 blocks first, then a
%   stable bubble pass on the selection key moves the selected eigenvalues to
%   the front.
%
%   Reference: B. Kagstrom and P. Poromaa, ACM Trans. Math. Software 22
%   (1996) 160-186 (TGEX2 block swapping); Z. Bai and J. W. Demmel, ACM Trans.
%   Math. Software 19 (1993) 201-232; G. H. Golub and C. F. Van Loan, "Matrix
%   Computations", 4th ed., sec. 7.7.
%
%   Difference from MATLAB: a real pair that contains 2-by-2 blocks is
%   returned in complex triangular form.

    if size(AA, 1) ~= size(AA, 2) || size(BB, 1) ~= size(AA, 1) || size(Q, 1) ~= size(AA, 1) || size(Z, 1) ~= size(AA, 1)
        error('MATLAB:ordqz:inputMustBeSquare', ...
              'All input matrices must be square and of the same size.');
    end
    AAS = AA;
    BBS = BB;
    QS = Q;
    ZS = Z;
    n = size(AA, 1);
    key = zeros(n, 1);
    A2 = zeros(2, 2);
    B2 = zeros(2, 2);
    Gr = zeros(2, 2);
    Gl = zeros(2, 2);
    v = zeros(2, 1);
    w = zeros(2, 1);
    lam = 0;
    i = 1;
    while i < n
        blk = 0;
        if abs(AAS(i + 1, i)) > 0
            blk = 1;
        end
        if abs(BBS(i + 1, i)) > 0
            blk = 1;
        end
        if blk == 1
            A2 = [AAS(i, i), AAS(i, i + 1); AAS(i + 1, i), AAS(i + 1, i + 1)];
            B2 = [BBS(i, i), BBS(i, i + 1); BBS(i + 1, i), BBS(i + 1, i + 1)];
            detA = A2(1, 1) * A2(2, 2) - A2(1, 2) * A2(2, 1);
            detB = B2(1, 1) * B2(2, 2) - B2(1, 2) * B2(2, 1);
            linB = -(A2(1, 1) * B2(2, 2) + B2(1, 1) * A2(2, 2) - A2(1, 2) * B2(2, 1) - B2(1, 2) * A2(2, 1));
            lam = Inf;
            if abs(detB) > 0
                sq = sqrt(linB * linB - 4 * detB * detA);
                t1 = (-linB + sq) / (2 * detB);
                t2 = (-linB - sq) / (2 * detB);
                lam = t1;
                if imag(t1) < imag(t2)
                    lam = t2;
                end
            elseif abs(linB) > 0
                lam = -detA / linB;
            end
            M = A2 - lam * B2;
            v = [M(1, 2); -M(1, 1)];
            nv = norm(v);
            if nv > 0
                v = v / nv;
                w = B2 * v;
                if norm(w) == 0
                    w = A2 * v;
                end
                nw = norm(w);
                if nw > 0
                    w = w / nw;
                    Gr = [v(1), -conj(v(2)); v(2), conj(v(1))];
                    Gl = [w(1), -conj(w(2)); w(2), conj(w(1))];
                    AAS(:, i:i + 1) = AAS(:, i:i + 1) * Gr;
                    csb = BBS(:, i:i + 1);
                    BBS(:, i:i + 1) = csb * Gr;
                    rw = AAS(i:i + 1, :);
                    AAS(i:i + 1, :) = Gl' * rw;
                    rw = BBS(i:i + 1, :);
                    BBS(i:i + 1, :) = Gl' * rw;
                    QS(:, i:i + 1) = QS(:, i:i + 1) * Gl;
                    ZS(:, i:i + 1) = ZS(:, i:i + 1) * Gr;
                    AAS(i + 1, i) = 0;
                    BBS(i + 1, i) = 0;
                end
            end
        end
        i = i + 1;
    end
    e = diag(AAS) ./ diag(BBS);
    if isnumeric(arg) || islogical(arg)
        if numel(arg) ~= n
            error('MATLAB:ordqz:vectorLengthMustMatchNumOfEigValues', ...
                  'The selector vector must have one entry per eigenvalue.');
        end
        if islogical(arg)
            key = 1 - reshape(double(arg), n, 1);
        else
            cl = reshape(arg, n, 1);
            for k = 1:n
                if cl(k) < 1 || cl(k) ~= round(cl(k))
                    error('MATLAB:ordqz:invalidClusters', ...
                          'Cluster labels must be positive integers.');
                end
            end
            key = cl;
        end
    elseif strcmp(arg, 'lhp')
        key = reshape(double(real(e) >= 0), n, 1);
    elseif strcmp(arg, 'rhp')
        key = reshape(double(real(e) <= 0), n, 1);
    elseif strcmp(arg, 'udi')
        key = reshape(double(abs(e) >= 1), n, 1);
    elseif strcmp(arg, 'udo')
        key = reshape(double(abs(e) <= 1), n, 1);
    else
        error('MATLAB:ordqz:unknownKeyword', 'Unknown region keyword %s.', arg);
    end
    for pass = 1:n - 1
        for k = n - 1:-1:pass
            if key(k) > key(k + 1)
                A2 = [AAS(k, k), AAS(k, k + 1); AAS(k + 1, k), AAS(k + 1, k + 1)];
                B2 = [BBS(k, k), BBS(k, k + 1); BBS(k + 1, k), BBS(k + 1, k + 1)];
                lam = Inf;
                if abs(B2(2, 2)) > 0
                    lam = A2(2, 2) / B2(2, 2);
                end
                M = A2 - lam * B2;
                v = [M(1, 2); -M(1, 1)];
                nv = norm(v);
                if nv > 0
                    v = v / nv;
                    w = B2 * v;
                    if norm(w) == 0
                        w = A2 * v;
                    end
                    nw = norm(w);
                    if nw > 0
                        w = w / nw;
                        Gr = [v(1), -conj(v(2)); v(2), conj(v(1))];
                        Gl = [w(1), -conj(w(2)); w(2), conj(w(1))];
                        AAS(:, k:k + 1) = AAS(:, k:k + 1) * Gr;
                        csb = BBS(:, k:k + 1);
                        BBS(:, k:k + 1) = csb * Gr;
                        rw = AAS(k:k + 1, :);
                        AAS(k:k + 1, :) = Gl' * rw;
                        rw = BBS(k:k + 1, :);
                        BBS(k:k + 1, :) = Gl' * rw;
                        QS(:, k:k + 1) = QS(:, k:k + 1) * Gl;
                        ZS(:, k:k + 1) = ZS(:, k:k + 1) * Gr;
                        AAS(k + 1, k) = 0;
                        BBS(k + 1, k) = 0;
                        tmp = key(k);
                        key(k) = key(k + 1);
                        key(k + 1) = tmp;
                    end
                end
            end
        end
    end
end
