% platform-eng-lead 独立复核（第二批）：钉住 R2026a stft 的位置式容量边界
% Leader 05:37 要求：补 stft(sig,32) 与 stft(sig,32,'OverlapLength',8) 两格 + 各自错误 ID
% 并且把首批那条成功的 name-value 原文一并重打，供 toolbox 补 AUDIT
% 全部 try/catch，不靠进程退出码判红绿
sig = sin(2*pi*5*(0:63)/64);

% ---- 位置式容量下界：x + 1 个值（采样率/采样时间）----
try
    [S5, F5, T5] = stft(sig, 32);
    fprintf('C1|stft(sig,32)|OK|sizeS=%s\n', mat2str(size(S5)));
catch e
    fprintf('C1|stft(sig,32)|ERR|%s|%s\n', e.identifier, e.message);
end

% ---- 位置式 + 一个 name-value：x, fs, NV ----
try
    [S6, F6, T6] = stft(sig, 32, 'OverlapLength', 8);
    fprintf('C2|stft(sig,32,''OverlapLength'',8)|OK|sizeS=%s\n', mat2str(size(S6)));
catch e
    fprintf('C2|stft(sig,32,''OverlapLength'',8)|ERR|%s|%s\n', e.identifier, e.message);
end

% ---- x + 2 个位置式值：是否仍合法（钉容量上限）----
try
    [S7, F7, T7] = stft(sig, 32, 8);
    fprintf('C3|stft(sig,32,8)|OK|sizeS=%s\n', mat2str(size(S7)));
catch e
    fprintf('C3|stft(sig,32,8)|ERR|%s\n', e.identifier);
end

% ---- 首批那条成功的 name-value：原文重打，供 AUDIT ----
fprintf('C4|CMD|%s\n', '[S4,F4,T4] = stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32)');
try
    [S4, F4, T4] = stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32);
    fprintf('C4|namevalue-3|OK|sizeS=%s|numelF=%d\n', mat2str(size(S4)), numel(F4));
catch e
    fprintf('C4|namevalue-3|ERR|%s|%s\n', e.identifier, e.message);
end

% ---- 逐个参数名单独验证（哪几个名字真的存在）----
names = {'Window','OverlapLength','FFTLength','SampleRate','FrequencyRange'};
for k = 1:numel(names)
    try
        [Sk, Fk, Tk] = stft(sig, names{k}, []);
        fprintf('P|%s|OK|sizeS=%s\n', names{k}, mat2str(size(Sk)));
    catch e
        fprintf('P|%s|ERR|%s\n', names{k}, e.identifier);
    end
end

disp('DONE');
