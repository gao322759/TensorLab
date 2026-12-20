function [x, fval] = zam_sa(fun, x0, lb, ub, options)
fprintf('ZS_IN nargin=%d class_fun=%s\n', nargin, class(fun));
n = numel(x0);
fprintf('ZS_n=%d size_x0=%s\n', n, mat2str(size(x0)));
x = x0(:);
fprintf('ZS_x_size=%s\n', mat2str(size(x)));
lo = -10 * ones(n, 1);
hi = 10 * ones(n, 1);
fprintf('ZS_lo_size=%s\n', mat2str(size(lo)));
if ~isempty(lb)
    if numel(lb) == 1
        lo = lb * ones(n, 1);
    else
        lo = lb(:);
    end
end
if ~isempty(ub)
    if numel(ub) == 1
        hi = ub * ones(n, 1);
    else
        hi = ub(:);
    end
end
fprintf('ZS_bounds_ok\n');
f = fun(x);
fprintf('ZS_f=%s size=%s\n', mat2str(f), mat2str(size(f)));
x = x;
fval = f;
end
