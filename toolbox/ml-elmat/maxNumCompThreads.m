function n = maxNumCompThreads()
%MAXNUMCOMPTHREADS Maximum number of computational threads.
%   N = MAXNUMCOMPTHREADS() returns a scalar thread-count hint.
%
%   【常量桩，不反映真实平台】内核未提供 CPU 拓扑/线程数查询 API
%   （docs/gaps.md K12：无宿主函数注册能力），可用的环境变量探针
%   （Windows 的 NUMBER_OF_PROCESSORS）依赖 STR2DOUBLE 解析，在未取值时
%   会返回 NaN，比固定 1 更不可用。故固定返回 1；该值只用于表明
%   "本实现未做线程数探测"，不代表真实核数。已列入反作弊名单。

    n = 1;
end
