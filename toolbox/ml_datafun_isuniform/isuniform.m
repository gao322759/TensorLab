function tf = isuniform(x)
%ISUNIFORM Determine if a vector is uniformly spaced.
%   TF = ISUNIFORM(X) returns true when the spacing between consecutive
%   elements is constant (within round-off), false otherwise.
%
%   Clean-room implementation.

    n = numel(x);
    if n < 2
        tf = true;
        return;
    end
    d1 = x(2) - x(1);
    tf = true;
    tol = 1e-10 * (abs(d1) + 1);
    for k = 2:n - 1
        dk = x(k + 1) - x(k);
        if abs(dk - d1) > tol
            tf = false;
        end
    end
end
