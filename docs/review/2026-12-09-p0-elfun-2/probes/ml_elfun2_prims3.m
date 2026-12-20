% MATLAB R2026a：elfun-2 第 3 组定点取证
format long g;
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
