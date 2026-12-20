% S2：§1.5 探针规则的已知盲区取证（常量型内置不可当函数句柄调用）
names = {'pi', 'eps', 'NaN', 'nan', 'Inf', 'inf', 'i', 'j', 'true', 'false'};
for k = 1:numel(names)
    nm = names{k};
    try
        h = str2func(nm); h();
        fprintf('S2\t%s\tNOERROR\n', nm);
    catch err
        fprintf('S2\t%s\tCAUGHT\t%s\n', nm, err.message);
    end
end
% 同一批名字作为「值」使用是否可用（证明它们存在）
fprintf('S2\tvalue_pi\t%.6f\n', pi);
fprintf('S2\tvalue_eps\t%.3e\n', eps);
fprintf('S2\tvalue_nan\t%d\n', isnan(NaN));
fprintf('S2\tvalue_true\t%d\n', true);
fprintf('S2\tvalue_i\t%d\n', abs(i * i + 1) < 1e-12);
