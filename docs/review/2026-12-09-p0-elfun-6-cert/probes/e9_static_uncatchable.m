% 判「编译期死 vs 运行期可捕获」：把静态引用包进 try/catch，看前后语句是否执行
disp('BEFORE-TRY');
try
    disp('INSIDE-TRY');
    z = y;
    fprintf('AFTER-READ|OK|%s\n', mat2str(z));
catch e
    fprintf('CAUGHT|%s\n', e.identifier);
end
disp('TAIL-AFTER-TRY');
