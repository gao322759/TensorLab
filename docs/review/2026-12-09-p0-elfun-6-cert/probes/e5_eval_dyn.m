% 继续定位：eval 实参"是否编译期常量"与 DynamicWorkspaceRequiresVm 的关系
try
    n = 2;
    s9 = num2str(n);
    v9 = eval([s9 ' + 1']);
    fprintf('P9|eval-runtime-built-string|OK|%s\n', mat2str(v9));
catch e
    fprintf('P9|eval-runtime-built-string|ERR|%s\n', e.identifier);
end

try
    f = @() '1+1';
    v10 = eval(f());
    fprintf('P10|eval-from-handle-call|OK|%s\n', mat2str(v10));
catch e
    fprintf('P10|eval-from-handle-call|ERR|%s\n', e.identifier);
end

try
    g = @(k) ['1+' k];
    v11 = eval(g('1'));
    fprintf('P11|eval-from-handle-arg|OK|%s\n', mat2str(v11));
catch e
    fprintf('P11|eval-from-handle-arg|ERR|%s\n', e.identifier);
end
disp('DONE');
