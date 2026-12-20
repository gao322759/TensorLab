% MATLAB R2026a：本批 12 函数异常用例真报错取证（identifier + message 原文）
try
    y=acosd('x');
    fprintf('acosd_a1 NO_ERROR\n');
catch err
    fprintf('acosd_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acosd(int8(1));
    fprintf('acosd_a2 NO_ERROR\n');
catch err
    fprintf('acosd_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acot('x');
    fprintf('acot_a1 NO_ERROR\n');
catch err
    fprintf('acot_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acot(1,2);
    fprintf('acot_a2 NO_ERROR\n');
catch err
    fprintf('acot_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acotd('x');
    fprintf('acotd_a1 NO_ERROR\n');
catch err
    fprintf('acotd_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acotd(int8(1));
    fprintf('acotd_a2 NO_ERROR\n');
catch err
    fprintf('acotd_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acoth('x');
    fprintf('acoth_a1 NO_ERROR\n');
catch err
    fprintf('acoth_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acoth(true);
    fprintf('acoth_a2 NO_ERROR\n');
catch err
    fprintf('acoth_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acsc('x');
    fprintf('acsc_a1 NO_ERROR\n');
catch err
    fprintf('acsc_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acsc(int8(1));
    fprintf('acsc_a2 NO_ERROR\n');
catch err
    fprintf('acsc_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acscd('x');
    fprintf('acscd_a1 NO_ERROR\n');
catch err
    fprintf('acscd_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acscd(int8(1));
    fprintf('acscd_a2 NO_ERROR\n');
catch err
    fprintf('acscd_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acsch('x');
    fprintf('acsch_a1 NO_ERROR\n');
catch err
    fprintf('acsch_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acsch(false);
    fprintf('acsch_a2 NO_ERROR\n');
catch err
    fprintf('acsch_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asec('x');
    fprintf('asec_a1 NO_ERROR\n');
catch err
    fprintf('asec_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asec(1,2);
    fprintf('asec_a2 NO_ERROR\n');
catch err
    fprintf('asec_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asecd('x');
    fprintf('asecd_a1 NO_ERROR\n');
catch err
    fprintf('asecd_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asecd(int8(1));
    fprintf('asecd_a2 NO_ERROR\n');
catch err
    fprintf('asecd_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asech('x');
    fprintf('asech_a1 NO_ERROR\n');
catch err
    fprintf('asech_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asech(true);
    fprintf('asech_a2 NO_ERROR\n');
catch err
    fprintf('asech_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asind('x');
    fprintf('asind_a1 NO_ERROR\n');
catch err
    fprintf('asind_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asind(true);
    fprintf('asind_a2 NO_ERROR\n');
catch err
    fprintf('asind_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=atan2d('x',1);
    fprintf('atan2d_a1 NO_ERROR\n');
catch err
    fprintf('atan2d_a1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=atan2d(1);
    fprintf('atan2d_a2 NO_ERROR\n');
catch err
    fprintf('atan2d_a2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
