% 定位 DynamicWorkspaceRequiresVm 的触发条件（run 路径，逐条隔离 try/catch）
try
    s = '1+1';
    v = eval(s);
    fprintf('P5|eval-varstring|OK|%s\n', mat2str(v));
catch e
    fprintf('P5|eval-varstring|ERR|%s\n', e.identifier);
end

try
    for i = 1:1
        v6 = eval('1+1');
    end
    fprintf('P6|eval-in-loop|OK|%s\n', mat2str(v6));
catch e
    fprintf('P6|eval-in-loop|ERR|%s\n', e.identifier);
end

try
    codes = {'1+1'};
    v7 = eval(codes{1});
    fprintf('P7|eval-cellstring|OK|%s\n', mat2str(v7));
catch e
    fprintf('P7|eval-cellstring|ERR|%s\n', e.identifier);
end

try
    s8 = ['1' '+1'];
    v8 = eval(s8);
    fprintf('P8|eval-concat-string|OK|%s\n', mat2str(v8));
catch e
    fprintf('P8|eval-concat-string|ERR|%s\n', e.identifier);
end
disp('DONE');
