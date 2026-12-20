% MATLAB R2026a：elfun-2 第 2 组定点取证
format long g;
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
