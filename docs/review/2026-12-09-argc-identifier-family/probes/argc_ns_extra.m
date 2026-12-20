% Shared probe (both sides, same body): namespace of data-type validators + narginchk/nargoutchk identifiers.
try
    y=acot('x');
    fprintf('N01 acot_char NO_ERROR\n');
catch err
    fprintf('N01 acot_char ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=atan2d('x',1);
    fprintf('N02 atan2d_char NO_ERROR\n');
catch err
    fprintf('N02 atan2d_char ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acotd('x');
    fprintf('N03 acotd_char NO_ERROR\n');
catch err
    fprintf('N03 acotd_char ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=g_nin(1);
    fprintf('N04 narginchk_toofew NO_ERROR\n');
catch err
    fprintf('N04 narginchk_toofew ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=g_nout();
    fprintf('N05 nargoutchk_toofew NO_ERROR\n');
catch err
    fprintf('N05 nargoutchk_toofew ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
fprintf('ARGC_NS_EXTRA_DONE\n');

function g_nin(a)
narginchk(2,3);
end

function g_nout()
nargoutchk(2,3);
end
