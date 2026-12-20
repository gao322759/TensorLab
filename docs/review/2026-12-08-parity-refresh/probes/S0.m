% S0 冒烟：验证「0 参探针」在本冻结 exe 上可用（str2func 与 feval 两路）
names = {'sqrt', 'innerNamespaces', 'addPath', 'particleswarm'};
for k = 1:numel(names)
    nm = names{k};
    try
        h = str2func(nm);
        h();
        fprintf('S0\t%s\tstr2func\tNOERROR\n', nm);
    catch err
        fprintf('S0\t%s\tstr2func\tCAUGHT\t%s\n', nm, err.message);
    end
    try
        feval(nm);
        fprintf('S0\t%s\tfeval\tNOERROR\n', nm);
    catch err
        fprintf('S0\t%s\tfeval\tCAUGHT\t%s\n', nm, err.message);
    end
end
