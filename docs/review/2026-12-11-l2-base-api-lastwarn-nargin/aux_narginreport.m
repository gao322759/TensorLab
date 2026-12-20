function [v, w] = aux_narginreport(a, b)
v = nargin;
if nargin < 2
w = -1;
else
w = b;
end
end
