% TL side namespace cross-check: which identifier namespace does the data-type validator use?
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
fprintf('ARGC_NS_DONE\n');
