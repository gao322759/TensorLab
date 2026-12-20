% TL：elfun-2 全量真值探针（76 条）（主树）
% （改前字节版：addpath 前置 before/ 目录）
addpath('F:\软件开发\TensorLab\docs\review\2026-12-09-p0-elfun-2\before');
disp(['WHICH atand -> ' which('atand')]);
disp(['WHICH cotd -> ' which('cotd')]);
disp(['WHICH cscd -> ' which('cscd')]);
disp(['WHICH coth -> ' which('coth')]);
disp(['WHICH reallog -> ' which('reallog')]);
disp(['WHICH realpow -> ' which('realpow')]);
try
    v = [atand(0), atand(-1*0)];
    fprintf('a01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('a01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atand(1), atand(-1), atand(1e-8), atand(-1e-8)];
    fprintf('a02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('a02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atand(Inf), atand(-Inf)];
    fprintf('a03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('a03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = atand(1i);
    fprintf('a04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('a04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cot(0), cot(-1*0)];
    fprintf('b01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('b01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cot(1), cot(-1), cot(pi/4)];
    fprintf('b02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('b02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cot(1e-8);
    fprintf('b03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('b03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cot(Inf), cot(-Inf)];
    fprintf('b04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('b04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cot(1i);
    fprintf('b05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('b05 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cotd(0), cotd(-1*0), cotd(180), cotd(-180)];
    fprintf('c01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('c01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cotd(45), cotd(90), cotd(135)];
    fprintf('c02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('c02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cotd(1e-8);
    fprintf('c03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('c03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cotd(1i);
    fprintf('c04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('c04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(0), coth(-1*0)];
    fprintf('d01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('d01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(1), coth(-1), coth(0.5)];
    fprintf('d02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('d02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(Inf), coth(-Inf)];
    fprintf('d03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('d03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = coth(1i);
    fprintf('d04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('d04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cplxpair([1i, -1i]);
    fprintf('e01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('e01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cplxpair([1+2i, 1-2i, 3]);
    fprintf('e02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('e02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cplxpair([2, 1i, -1i, 1]);
    fprintf('e03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('e03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [csc(0), csc(-1*0)];
    fprintf('f01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('f01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [csc(pi/2), csc(-pi/2), csc(1)];
    fprintf('f02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('f02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [csc(Inf), csc(-Inf)];
    fprintf('f03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('f03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = csc(1i);
    fprintf('f04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('f04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cscd(0), cscd(180), cscd(360), cscd(-180)];
    fprintf('g01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('g01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cscd(90), cscd(-90), cscd(30)];
    fprintf('g02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('g02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = cscd(1e-8);
    fprintf('g03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('g03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [csch(0), csch(-1*0)];
    fprintf('h01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('h01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [csch(1), csch(-1), csch(0.5)];
    fprintf('h02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('h02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [csch(Inf), csch(-Inf)];
    fprintf('h03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('h03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = csch(1i);
    fprintf('h04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('h04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [nthroot(8,3), nthroot(-8,3)];
    fprintf('i01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('i01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [nthroot(16,4), nthroot(-16,4)];
    fprintf('i02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('i02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [nthroot(0,3), nthroot(-1,5)];
    fprintf('i03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('i03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = nthroot(-8,2);
    fprintf('i04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('i04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [reallog(1), reallog(exp(1))];
    fprintf('j01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('j01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = reallog(0);
    fprintf('j02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('j02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = reallog(1e-300);
    fprintf('j03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('j03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = reallog(-1);
    fprintf('j04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('j04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [realpow(2,3), realpow(-2,3)];
    fprintf('k01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('k01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = realpow(2,0.5);
    fprintf('k02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('k02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = realpow(-2,0.5);
    fprintf('k03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('k03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [realpow(2,0), realpow(0,0)];
    fprintf('k04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('k04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = realpow(-8,1/3);
    fprintf('k05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('k05 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [sec(0), sec(pi), sec(-1*0)];
    fprintf('l01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('l01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = sec(pi/2);
    fprintf('l02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('l02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [sec(1), sec(-1), sec(pi/3)];
    fprintf('l03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('l03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [sec(Inf), sec(-Inf)];
    fprintf('l04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('l04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = sec(1i);
    fprintf('l05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('l05 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atand(1i), atand(-1i)];
    fprintf('m01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atand(2i), atand(-2i)];
    fprintf('m02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atand(0.5i), atand(-0.5i)];
    fprintf('m03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atand(1+1i), atand(1-1i)];
    fprintf('m04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(20), coth(-20)];
    fprintf('m05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m05 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(700), coth(-700)];
    fprintf('m06 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m06 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(1000), coth(-1000)];
    fprintf('m07 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m07 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(Inf), coth(-Inf)];
    fprintf('m08 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m08 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(1+1i), coth(1-1i)];
    fprintf('m09 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m09 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [reallog(1i), reallog(1+1i)];
    fprintf('m10 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m10 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [realpow(1i,2), realpow(1+1i,2)];
    fprintf('m11 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m11 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [realpow(-2,-3), realpow(-2,2)];
    fprintf('m12 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m12 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [nthroot(-8,3), nthroot(-32,5)];
    fprintf('m13 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m13 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cscd(0), cscd(180)];
    fprintf('m14 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m14 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cotd(180), cotd(-180)];
    fprintf('m15 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m15 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atan(1i), atan(-1i), atan(2i), atan(-2i)];
    fprintf('m16 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('m16 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cotd(-180), cotd(180), cotd(360), cotd(-360), cotd(540), cotd(-540)];
    fprintf('n01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cotd(-90), cotd(90), cotd(-270), cotd(270)];
    fprintf('n02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cotd(-0), cotd(0)];
    fprintf('n03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(1000+1i), coth(-1000+1i)];
    fprintf('n04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(0+1i), coth(1i)];
    fprintf('n05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n05 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [realpow(2,1i), realpow(2,0.5+0i)];
    fprintf('n06 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n06 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [realpow(1i,2)];
    fprintf('n07 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n07 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [reallog(2i)];
    fprintf('n08 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n08 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [atand(3i), atand(-3i), atand(1.5i), atand(-1.5i)];
    fprintf('n09 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n09 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cscd(-180), cscd(180), cscd(-360), cscd(360)];
    fprintf('n10 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n10 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cotd(30), cotd(-30), cotd(150), cotd(-150)];
    fprintf('n11 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('n11 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
