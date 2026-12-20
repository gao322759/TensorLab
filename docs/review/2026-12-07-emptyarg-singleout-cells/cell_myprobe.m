function y = myprobe(fun, x0, lb, ub, options)
%MYPROBE 最小复刻：带默认值 arguments 的用户函数文件，体内调用 fun。
    arguments
        fun
        x0
        lb = []
        ub = []
        options = []
    end
    fprintf('MYPROBE_NARGIN %d lb_empty=%d ub_empty=%d opt_empty=%d\n', nargin, isempty(lb), isempty(ub), isempty(options));
    f = fun(x0);
    fprintf('MYPROBE_CALLED 1\n');
    y = f;
end
