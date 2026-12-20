% MATLAB R2026a：SIND/COSD 符号零点根因取证
format long g;
try
    v = [sind(180), sind(-180), 1/sind(180), 1/sind(-180)];
    fprintf('q01 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('q01 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [sind(360), sind(-360), 1/sind(360), 1/sind(-360)];
    fprintf('q02 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('q02 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [cosd(180), cosd(-180), cosd(360), cosd(-360)];
    fprintf('q03 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('q03 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [1/(0), 1/(-1*0)];
    fprintf('q04 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('q04 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
try
    v = [sind(0), sind(-1*0), 1/sind(0), 1/sind(-1*0)];
    fprintf('q05 RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
catch ME
    fprintf('q05 ERRID=%s MSG=%s\n', ME.identifier, ME.message);
end
