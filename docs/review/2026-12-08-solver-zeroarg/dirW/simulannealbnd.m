function [x, fval] = simulannealbnd(fun, x0, lb, ub, options)
fprintf('ZSHADOW nargin=%d\n', nargin);
fprintf('ZSHADOW x0_size=%s\n', mat2str(size(x0)));
x = x0;
fval = 0;
end
