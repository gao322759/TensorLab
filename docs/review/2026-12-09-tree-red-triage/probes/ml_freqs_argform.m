% 为「freqs 标量第二参数」这条裁决材料取证：把 h 与 w 的长度、全部元素原样打印出来。
% 逐字对应 tests/tl-commands/tests/adversarial.rs 的三处调用。
format long

% ① adversarial.rs:665  h1=freqs([1],[1 1],[0 1]); h2=freqs([2],[1 2],1);
try
    [h1,w1] = freqs([1],[1 1],[0 1]);
    fprintf('CASE1 numel_h=%d numel_w=%d w_full=%s h_abs_full=%s\n', ...
        numel(h1), numel(w1), mat2str(w1,10), mat2str(abs(h1),10));
catch err
    fprintf('CASE1 ERROR %s\n', err.message);
end

try
    [h2,w2] = freqs([2],[1 2],1);
    fprintf('CASE2 numel_h=%d numel_w=%d w_full=%s h_abs_full=%s\n', ...
        numel(h2), numel(w2), mat2str(w2,10), mat2str(abs(h2),10));
catch err
    fprintf('CASE2 ERROR %s\n', err.message);
end

% ② adversarial.rs:859  h=freqs([1],[1 1],1);   （原始行只用单输出，这里同时取 w）
try
    [h,w] = freqs([1],[1 1],1);
    fprintf('CASE3 numel_h=%d numel_w=%d w_full=%s h_abs_full=%s\n', ...
        numel(h), numel(w), mat2str(w,10), mat2str(abs(h),10));
catch err
    fprintf('CASE3 ERROR %s\n', err.message);
end

% ③ 对照：把标量当「频率」的写法（向量）与「点数」的写法
try
    [h,w] = freqs([1],[1 1],[1]);
    fprintf('CASE4_VEC numel_h=%d numel_w=%d w_full=%s h_abs_full=%s\n', ...
        numel(h), numel(w), mat2str(w,10), mat2str(abs(h),10));
catch err
    fprintf('CASE4_VEC ERROR %s\n', err.message);
end

try
    [h,w] = freqs([1],[1 1],2);
    fprintf('CASE5_N2 numel_h=%d numel_w=%d w_full=%s h_abs_full=%s\n', ...
        numel(h), numel(w), mat2str(w,10), mat2str(abs(h),10));
catch err
    fprintf('CASE5_N2 ERROR %s\n', err.message);
end

try
    [h,w] = freqs([1],[1 1]);
    fprintf('CASE6_DEFAULT numel_h=%d numel_w=%d w_first=%s w_last=%s h_abs_first=%s h_abs_last=%s\n', ...
        numel(h), numel(w), mat2str(w(1),10), mat2str(w(end),10), ...
        mat2str(abs(h(1)),10), mat2str(abs(h(end)),10));
catch err
    fprintf('CASE6_DEFAULT ERROR %s\n', err.message);
end
