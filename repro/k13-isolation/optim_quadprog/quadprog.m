function x = quadprog(H, f)
%QUADPROG K13 隔离交付实验夹具（**不是** toolbox 交付物，只在 repro/ 下使用）。
%   形态与 repro/k13-quadprog-pollution/quadprog.m 一致：一个公开函数 +
%   一个同文件局部函数 = 同一目录下 2 个语义函数定义，正好是 K13 的触发形态。
%
%   本任务只回答"独立顶级目录能否避开目录级污染"，不交付 quadprog 实现，
%   因此这里只保留文件形态、用无约束步验证局部函数可解析。
%   数值正确性不属于本任务范围（v0.2 的完整实现已验证解 [1.5, 2.5]、fval -12.5；
%   见 docs/gaps.md K13）。
    x = qp_step(H, f);
end

function x = qp_step(H, f)
%QP_STEP 无约束步（夹具：只验证同文件局部函数能被解析）。
    x = -inv(H) * f(:);
end
