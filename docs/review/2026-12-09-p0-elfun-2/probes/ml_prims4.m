% MATLAB R2026a：elfun-2 补验
format long g;
try
    v = realpow([2 3],[1 2 3]);
    fprintf('r01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('r01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [real(atand(1+2i)), imag(atand(1+2i))];
    fprintf('r02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('r02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [real(atand(3+1i)), imag(atand(3+1i))];
    fprintf('r03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('r03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [coth(710), coth(-710), coth(709), coth(-709)];
    fprintf('r04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('r04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [real(coth(1000-1i)), imag(coth(1000-1i))];
    fprintf('r05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('r05 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [real(cotd(180-1e-9)), real(cotd(-180+1e-9)), real(cscd(-180+1e-9))];
    fprintf('r06 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('r06 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
