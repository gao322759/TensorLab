function [dFdy, fac, g, nFevals, nFCalls] = numjac(F, t, y, Fty, thresh, fac0, vectorized, S, gg)
%NUMJAC Numerically compute the Jacobian dF/dY of function F(T,Y).
%   [DFDY,FAC] = NUMJAC(F,T,Y,FTY,THRESH,FAC,VECTORIZED) approximates the
%   Jacobian of F(T,Y) by one-sided finite differences, where FTY = F(T,Y).
%   THRESH is a positive threshold of significance for Y and FAC is working
%   storage: pass [] on the first call and the previously returned FAC later.
%
%   Clean-room implementation: forward differences with the increment
%   H(J) = FAC(J)*MAX(ABS(Y(J)),THRESH(J)).  Documented gap: the sparse
%   pattern S, the G working storage and the VECTORIZED fast path are not
%   exploited (a dense, non-vectorized Jacobian is always returned); cell
%   array THRESH is not supported.
%
%   Note: the input arguments are copied into local variables before use.
%   Reassigning an input parameter to a different shape and then calling the
%   function handle inside a loop overflows the compiler stack (K35).

    if nargin < 6
        error('MATLAB:numjac:NotEnoughInputs', 'NUMJAC requires at least 6 input arguments.');
    end
    yy = reshape(y, numel(y), 1);
    fty = reshape(Fty, numel(Fty), 1);
    ny = numel(yy);
    nfy = numel(fty);
    thv = reshape(thresh, numel(thresh), 1);
    if numel(thv) == 1
        thv = thv(1) * ones(ny, 1);
    end
    if isempty(fac0)
        fac = sqrt(eps) * ones(ny, 1);
    else
        fac = reshape(fac0, numel(fac0), 1);
    end
    nFCalls = 0;
    if ny == 1
        h = fac(1) * max(abs(yy(1)), thv(1));
        dFdy = (F(t, yy(1) + h) - fty) / h;
        nFCalls = 1;
    else
        dFdy = zeros(nfy, ny);
        for j = 1:ny
            h = fac(j) * max(abs(yy(j)), thv(j));
            yp = yy;
            yp(j) = yy(j) + h;
            dFdy(:, j) = (F(t, yp) - fty) / h;
            nFCalls = nFCalls + 1;
        end
    end
    nFevals = nFCalls;
    g = zeros(ny, 1);
end
