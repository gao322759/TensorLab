function theta = subspace(A, B)
%SUBSPACE Angle between two subspaces.
%   THETA = SUBSPACE(A,B) returns the angle (in radians) between the column
%   spaces of A and B.  The angle is computed from the largest principal
%   angle, i.e. THETA = ACOS(SIGMA_MAX(QA'*QB)) with orthonormal bases QA,QB.
%
%   Clean-room implementation (Golub & Van Loan, Matrix Computations, 4th
%   ed., sec. 12.4.3: principal angles via the SVD of QA'*QB).

    Qa = orth(A);
    Qb = orth(B);
    ra = size(Qa);
    rb = size(Qb);
    if ra(2) == 0 || rb(2) == 0
        theta = pi / 2;
        return;
    end
    S = svd(Qa' * Qb);
    s1 = 0;
    for i = 1:numel(S)
        if S(i) > s1
            s1 = S(i);
        end
    end
    if s1 > 1
        s1 = 1;
    end
    if s1 < 0
        s1 = 0;
    end
    theta = acos(s1);
end
