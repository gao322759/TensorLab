function [R1, p] = cholupdate(R, x, op)
%CHOLUPDATE Rank-1 update of an upper triangular Cholesky factor.
%   R1 = CHOLUPDATE(R,X) returns the upper triangular Cholesky factor of
%   R'*R + X*X'.  R1 = CHOLUPDATE(R,X,'-') performs the downdate
%   R'*R - X*X'; if the downdated matrix is not positive definite the call
%   fails with an identifier.
%
%   The update sweeps down the triangular factor applying Givens rotations;
%   the downdate is the same sweep with the rotation signs reversed.
%
%   Reference: Gill, Golub, Murray & Saunders, "Methods for modifying
%   matrix factorizations", Math. Comp. 28(126), 1974; Golub & Van Loan,
%   Matrix Computations, 4th ed., §6.5.4 (rank-one Cholesky update).
%
%   Kernel note: file functions cannot read NARGOUT (RunMat K1), so the
%   two-output form always reports p = 0 on success and raises the same
%   error as the one-output form when the downdate fails.
    arguments
        R
        x
        op = '+'
    end
    [m, n] = size(R);
    if m ~= n
        error('cholupdate:invalidR', 'The first input must be a square matrix.');
    end
    for i = 1:n
        for j = 1:i - 1
            if R(i, j) ~= 0
                error('cholupdate:invalidR', ...
                      'The first input must be upper triangular.');
            end
        end
        if imag(R(i, i)) ~= 0
            error('cholupdate:invalidR', ...
                  'The diagonal of the first input must be real.');
        end
    end
    nx = numel(x);
    if nx ~= n
        error('cholupdate:invalidX', ...
              'The second input must be a vector of the same length as R.');
    end
    if ~(strcmp(op, '+') || strcmp(op, '-'))
        error('cholupdate:invalidOp', 'The third input must be ''+'' or ''-''.');
    end
    update = strcmp(op, '+');
    % Work with R in place and X as a row vector: every read/write below is
    % a row slice or a scalar, which avoids the column-range read rewrite
    % of this kernel build.
    xr = reshape(x, 1, n);
    p = 0;
    for k = 1:n
        rk = R(k, k);
        xk = xr(k);
        if update
            r = sqrt(rk * rk + xk * xk);
        else
            d2 = rk * rk - xk * xk;
            if d2 <= 0
                error('MATLAB:cholupdate:downdatedMatrixNotPosDef', ...
                      'The downdated matrix is not positive definite.');
            end
            r = sqrt(d2);
        end
        if r == 0
            error('cholupdate:zeroPivot', ...
                  'The Cholesky factor has a zero diagonal entry.');
        end
        c = r / rk;
        s = xk / rk;
        R(k, k) = r;
        if k < n
            row = R(k, k + 1:n);
            xrow = xr(k + 1:n);
            if update
                newrow = (row + s * xrow) / c;
                xr(k + 1:n) = c * xrow - s * newrow;
            else
                newrow = (row - s * xrow) / c;
                xr(k + 1:n) = c * xrow - s * newrow;
            end
            R(k, k + 1:n) = newrow;
        end
    end
    R1 = R;
end
