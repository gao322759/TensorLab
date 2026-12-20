function s = bvpinit(x, yinit)
%BVPINIT Form an initial guess for boundary value problem solvers.
%   S = BVPINIT(X,YINIT) returns a structure with fields 'solver', 'x', 'y'
%   and 'yinit' that serves as the initial mesh/guess for BVP solvers.  Y has
%   one row per solution component and one column per mesh node.
%
%   Clean-room implementation.  Documented gap: the parameter form
%   BVPINIT(X,YINIT,PARAMS) and function-valued YINIT are not supported.

    xv = x;
    n = numel(xv);
    if n == 0
        error('MATLAB:bvpinit:emptyMesh', 'The initial mesh X must not be empty.');
    end
    k = numel(yinit);
    if k == 0
        error('MATLAB:bvpinit:emptyGuess', 'The initial guess YINIT must not be empty.');
    end
    yc = reshape(double(yinit), k, 1);
    y = zeros(k, n);
    for r = 1:k
        for c = 1:n
            y(r, c) = yc(r);
        end
    end
    s = struct('solver', 'bvp4c', 'x', xv, 'y', y, 'yinit', yinit);
end
