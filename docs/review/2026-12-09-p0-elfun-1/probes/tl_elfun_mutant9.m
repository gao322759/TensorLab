% 判别力实测：把合成变异体目录前置到搜索路径，再跑 9 条新用例的原表达式。
% 变异体只改 ±0 分支语义（恢复修前"不区分 ±0"），其余 body 与当前实现逐字相同。
addpath('F:\软件开发\TensorLab\.tmp\elfun_mutants');
fprintf('WHICH acot  = %s\n', which('acot'));
fprintf('WHICH asecd = %s\n', which('asecd'));
v = [acot(0), acot(-1*0)];
fprintf('m01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [acotd(0), acotd(-1*0)];
fprintf('m02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [imag(acoth(0)), imag(acoth(-1*0))];
fprintf('m03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [sign(acsch(0)), sign(acsch(-1*0))];
fprintf('m04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [sign(asech(0)), double(isnan(asech(-1*0)))];
fprintf('m05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))];
fprintf('m06 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(acscd(0)), real(acscd(-1*0)), sign(imag(acscd(0))), sign(imag(acscd(-1*0)))];
fprintf('m07 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(asec(0)), real(asec(-1*0)), sign(imag(asec(0))), sign(imag(asec(-1*0)))];
fprintf('m08 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
v = [real(asecd(0)), real(asecd(-1*0)), sign(imag(asecd(0))), sign(imag(asecd(-1*0)))];
fprintf('m09 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
