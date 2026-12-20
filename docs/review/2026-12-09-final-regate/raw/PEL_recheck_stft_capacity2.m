% platform-eng-lead 独立复核（第三批）：用足够长的信号钉住 R2026a stft 位置式容量上限
% 第二批用 64 点信号 => stft(sig,32) 报 InvalidWindowLength（默认窗长 128 > 64），语法合法性被掩盖
% 本批改用 256 点信号，排除信号长度干扰，只看「位置式能塞几个值」
sig = sin(2*pi*5*(0:255)/256);   % 256 点，远大于默认窗长 128

try
    [S1, F1, T1] = stft(sig, 32);
    fprintf('D1|stft(sig256,32)|OK|sizeS=%s|numelF=%d\n', mat2str(size(S1)), numel(F1));
catch e
    fprintf('D1|stft(sig256,32)|ERR|%s|%s\n', e.identifier, e.message);
end

try
    [S2, F2, T2] = stft(sig, 32, 8);
    fprintf('D2|stft(sig256,32,8)|OK|sizeS=%s\n', mat2str(size(S2)));
catch e
    fprintf('D2|stft(sig256,32,8)|ERR|%s|%s\n', e.identifier, e.message);
end

try
    [S3, F3, T3] = stft(sig, 32, 8, 4);
    fprintf('D3|stft(sig256,32,8,4)|OK|sizeS=%s\n', mat2str(size(S3)));
catch e
    fprintf('D3|stft(sig256,32,8,4)|ERR|%s|%s\n', e.identifier, e.message);
end

try
    [S4, F4, T4] = stft(sig, 32, 8, 4, 8);
    fprintf('D4|stft(sig256,32,8,4,8)|OK|sizeS=%s\n', mat2str(size(S4)));
catch e
    fprintf('D4|stft(sig256,32,8,4,8)|ERR|%s|%s\n', e.identifier, e.message);
end

try
    [S5, F5, T5] = stft(sig, 32, 'OverlapLength', 8, 'FFTLength', 32);
    fprintf('D5|stft(sig256,32,NV,NV)|OK|sizeS=%s|numelF=%d\n', mat2str(size(S5)), numel(F5));
catch e
    fprintf('D5|stft(sig256,32,NV,NV)|ERR|%s|%s\n', e.identifier, e.message);
end

disp('DONE');
