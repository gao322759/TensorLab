% S3：addpath / addPath 同轮对照（回答「2214 vs 2213 差的那 1 行」）
names = {'addpath', 'addPath', 'ADDPATH'};
for k = 1:numel(names)
    nm = names{k};
    try
        h = str2func(nm); h();
        fprintf('S3\t%s\tNOERROR\n', nm);
    catch err
        fprintf('S3\t%s\tCAUGHT\t%s\n', nm, err.message);
    end
end
