% S1：两条抽样边界的补充取证
%   (1) license：在仓库根 cwd 下解析到 LICENSE 文本文件 → 换到无同名文件的 cwd 再探一次
%   (2) Inf：常量型内置，0 参句柄调用失败 vs 作为值可用
try
    h = str2func('license'); h();
    fprintf('S1\tlicense_handle\tNOERROR\n');
catch err
    fprintf('S1\tlicense_handle\tCAUGHT\t%s\n', err.message);
end
x = Inf;
fprintf('S1\tInf_as_value\t%.17g\n', x);
try
    h2 = str2func('Inf'); h2();
    fprintf('S1\tInf_handle\tNOERROR\n');
catch err
    fprintf('S1\tInf_handle\tCAUGHT\t%s\n', err.message);
end
z = ones(2,2) * Inf;
fprintf('S1\tInf_array_size\t%d\t%d\n', size(z,1), size(z,2));
fprintf('S1\tInf_isinf\t%d\n', isinf(z(1,1)));
