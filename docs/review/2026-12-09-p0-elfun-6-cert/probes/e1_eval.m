% 单元探针：eval 字面量（run 路径与 MATLAB 真值共用）
try
    v = eval('1+1');
    fprintf('P1|eval-literal|OK|%s\n', mat2str(v));
catch e
    fprintf('P1|eval-literal|ERR|%s\n', e.identifier);
end
disp('DONE');
