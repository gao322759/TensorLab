% TL：elfun-2 新增 6 条用例取值（改前字节 addpath 前置）
format long;
addpath('F:\软件开发\TensorLab\docs\review\2026-12-09-p0-elfun-2\before');
disp(['WHICH cotd -> ' which('cotd')]);
try
    y=[sign(real(atand(1i))) real(atand(2i)) imag(atand(2i)) real(atand(-2i)) imag(atand(-2i))];
    fprintf('c_atand RE=%s IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch ME
    fprintf('c_atand ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    y=[sign(cotd(-180)) sign(cotd(180)) sign(cotd(-1*0)) sign(cotd(-360))];
    fprintf('c_cotd RE=%s IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch ME
    fprintf('c_cotd ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    y=[coth(1000) coth(-1000) coth(1e3+1i) sign(coth(Inf))];
    fprintf('c_coth RE=%s IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch ME
    fprintf('c_coth ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    y=[sign(cscd(-180)) sign(cscd(180)) sign(cscd(-360)) sign(cscd(360))];
    fprintf('c_cscd RE=%s IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch ME
    fprintf('c_cscd ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    y=reallog([1 2i]);
    fprintf('c_reallog RE=%s IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch ME
    fprintf('c_reallog ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    y=realpow([1i 2],[1 2]);
    fprintf('c_realpow RE=%s IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch ME
    fprintf('c_realpow ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
