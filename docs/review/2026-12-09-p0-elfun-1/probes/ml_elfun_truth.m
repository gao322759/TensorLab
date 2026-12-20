% MATLAB R2026a 真值：p0-elfun 第 1 批 12 函数的边界/复数/异常探针。只打印，不做断言。
format long g
% 负零构造函数（-1*0 在 IEEE 下保留符号位，1/nz 为 -Inf 可自证）
nz = -1 * 0;
v = acosd([0.5 -0.5]);
fprintf('acosd_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acosd([-1 1]);
fprintf('acosd_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acosd(0.5+0.5i);
fprintf('acosd_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acosd([2 -2]);
fprintf('acosd_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acosd(2);
fprintf('acosd_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = acosd('x');
    fprintf('acosd_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acosd_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = acosd(true);
    fprintf('acosd_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acosd_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = asind([0.5 -0.5]);
fprintf('asind_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asind([-1 1]);
fprintf('asind_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asind(0.5+0.5i);
fprintf('asind_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asind([2 -2]);
fprintf('asind_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asind(2);
fprintf('asind_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = asind('x');
    fprintf('asind_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asind_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = asind(true);
    fprintf('asind_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asind_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = acot([1 2 -1 -2]);
fprintf('acot_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acot(0);
fprintf('acot_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acot([1i, 2i, -1i, -2i]);
fprintf('acot_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acot([Inf -Inf]);
fprintf('acot_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acot(0.5i);
fprintf('acot_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = acot('x');
    fprintf('acot_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acot_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = acot(true);
    fprintf('acot_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acot_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = acotd([1 2 -1 -2]);
fprintf('acotd_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acotd(0);
fprintf('acotd_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acotd([1i, 2i, -1i, -2i]);
fprintf('acotd_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acotd([Inf -Inf]);
fprintf('acotd_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acotd(0.5i);
fprintf('acotd_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = acotd('x');
    fprintf('acotd_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acotd_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = acotd(true);
    fprintf('acotd_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acotd_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = acoth([2 -2 1.5]);
fprintf('acoth_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acoth(0.5+0.5i);
fprintf('acoth_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acoth(-3);
fprintf('acoth_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acoth([1 -1]);
fprintf('acoth_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acoth([0.5 -0.5]);
fprintf('acoth_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = acoth('x');
    fprintf('acoth_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acoth_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = acoth(true);
    fprintf('acoth_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acoth_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = acsch([0.5 2 -2]);
fprintf('acsch_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsch(1i);
fprintf('acsch_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsch(-1.5);
fprintf('acsch_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsch([0 -0]);
fprintf('acsch_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsch([1e-300 Inf]);
fprintf('acsch_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = acsch('x');
    fprintf('acsch_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acsch_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = acsch(true);
    fprintf('acsch_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acsch_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = asech([0.5 0.25 -0.5]);
fprintf('asech_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asech(1i);
fprintf('asech_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asech(0.9);
fprintf('asech_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asech([0 1 -1]);
fprintf('asech_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asech([2 -2]);
fprintf('asech_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = asech('x');
    fprintf('asech_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asech_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = asech(true);
    fprintf('asech_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asech_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = acsc([2 -2 1.5]);
fprintf('acsc_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsc(1i);
fprintf('acsc_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsc(-3);
fprintf('acsc_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsc([0.5 -0.5]);
fprintf('acsc_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acsc([0 -0]);
fprintf('acsc_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = acsc('x');
    fprintf('acsc_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acsc_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = acsc(true);
    fprintf('acsc_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acsc_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = acscd([2 -2 1.5]);
fprintf('acscd_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acscd(1i);
fprintf('acscd_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acscd(-3);
fprintf('acscd_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acscd([0.5 -0.5]);
fprintf('acscd_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = acscd([0 -0]);
fprintf('acscd_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = acscd('x');
    fprintf('acscd_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acscd_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = acscd(true);
    fprintf('acscd_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('acscd_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = asec([2 -2 1.5]);
fprintf('asec_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asec(1i);
fprintf('asec_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asec(-3);
fprintf('asec_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asec([0.5 -0.5]);
fprintf('asec_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asec([0 -0]);
fprintf('asec_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = asec('x');
    fprintf('asec_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asec_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = asec(true);
    fprintf('asec_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asec_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = asecd([2 -2 1.5]);
fprintf('asecd_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asecd(1i);
fprintf('asecd_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asecd(-3);
fprintf('asecd_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asecd([0.5 -0.5]);
fprintf('asecd_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = asecd([0 -0]);
fprintf('asecd_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = asecd('x');
    fprintf('asecd_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asecd_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = asecd(true);
    fprintf('asecd_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('asecd_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
v = atan2d([1 -1 1 -1],[1 1 -1 -1]);
fprintf('atan2d_n1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = atan2d([0 0],[1 -1]);
fprintf('atan2d_n2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = atan2d([1 -1],[0 0]);
fprintf('atan2d_n3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = atan2d(0,0);
fprintf('atan2d_b1 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = atan2d(nz,0);
fprintf('atan2d_b2 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = atan2d([nz nz 0],[nz -1 -1]);
fprintf('atan2d_b3 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = atan2d([1e-300 -1e-300],[-1 -1]);
fprintf('atan2d_b4 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    v = atan2d('x',1);
    fprintf('atan2d_a1 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('atan2d_a1 ERR id=%s msg=%s\n', err.identifier, err.message);
end
try
    v = atan2d(1);
    fprintf('atan2d_a2 NO_ERROR RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch err
    fprintf('atan2d_a2 ERR id=%s msg=%s\n', err.identifier, err.message);
end
