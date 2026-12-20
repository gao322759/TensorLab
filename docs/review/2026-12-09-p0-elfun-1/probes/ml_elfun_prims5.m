% MATLAB R2026a 第 5 组：±0 差异点的有限投影（拟固化用例）
format long g
v = [acot(0), acot(-1*0)];
fprintf('c01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [acotd(0), acotd(-1*0)];
fprintf('c02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [imag(acoth(0)), imag(acoth(-1*0))];
fprintf('c03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [sign(acsch(0)), sign(acsch(-1*0))];
fprintf('c04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [sign(asech(0)), double(isnan(asech(-1*0)))];
fprintf('c05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))];
fprintf('c06 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(acscd(0)), real(acscd(-1*0)), sign(imag(acscd(0))), sign(imag(acscd(-1*0)))];
fprintf('c07 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(asec(0)), real(asec(-1*0)), sign(imag(asec(0))), sign(imag(asec(-1*0)))];
fprintf('c08 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(asecd(0)), real(asecd(-1*0)), sign(imag(asecd(0))), sign(imag(asecd(-1*0)))];
fprintf('c09 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
