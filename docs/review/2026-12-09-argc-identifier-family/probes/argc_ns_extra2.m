% Corrected N04/N05: the first version requested an output from a 0-output function,
% so MATLAB rejected on output count BEFORE the body ran (probe construction defect).
% Fix: N04 call without assignment; N05 give the function one declared output so 1 output is legal.
try
    g_nin(1);
    fprintf('N04 narginchk_toofew NO_ERROR\n');
catch err
    fprintf('N04 narginchk_toofew ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=g_nout2();
    fprintf('N05 nargoutchk_toofew NO_ERROR\n');
catch err
    fprintf('N05 nargoutchk_toofew ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
fprintf('ARGC_NS_EXTRA2_DONE\n');

function g_nin(a)
narginchk(2,3);
end

function y=g_nout2()
nargoutchk(2,3);
y=1;
end
