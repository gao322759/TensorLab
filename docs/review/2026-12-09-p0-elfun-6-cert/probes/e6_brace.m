% 收敛：是不是"cell 花括号索引"这一形态本身触发 DynamicWorkspaceRequiresVm
try
    c = {'1+1'};
    s12 = c{1};
    v12 = eval(s12);
    fprintf('P12|brace-then-var-eval|OK|%s\n', mat2str(v12));
catch e
    fprintf('P12|brace-then-var-eval|ERR|%s\n', e.identifier);
end

try
    c13 = {'1+1'};
    fprintf('P13|brace-index-direct|OK|%s\n', c13{1});
catch e
    fprintf('P13|brace-index-direct|ERR|%s\n', e.identifier);
end

try
    c14 = {'abc'};
    s14 = c14{1};
    fprintf('P14|brace-to-var-only|OK|%s\n', s14);
catch e
    fprintf('P14|brace-to-var-only|ERR|%s\n', e.identifier);
end

try
    c15 = {'1+1'};
    v15 = eval(c15{1});
    fprintf('P15|eval-brace-inline|OK|%s\n', mat2str(v15));
catch e
    fprintf('P15|eval-brace-inline|ERR|%s\n', e.identifier);
end
disp('DONE');
