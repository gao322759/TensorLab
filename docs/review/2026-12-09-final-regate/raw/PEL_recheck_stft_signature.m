% platform-eng-lead 独立复核：R2026a 下 stft 的「位置式 5 参」是否为合法签名
% 目的：toolbox-lead 报「改后 demo :56 `stft(sig,32,8,4,8)` 在 R2026a 报错」，我独立验证该签名本身
% 只测签名，不测数值；全部 try/catch，不靠进程退出码判红绿
sig = sin(2*pi*5*(0:63)/64);

try
    [S, F, T] = stft(sig, 32, 8, 4, 8);
    fprintf('P1|stft-5pos|OK|sizeS=%s\n', mat2str(size(S)));
catch e
    fprintf('P1|stft-5pos|ERR|%s\n', e.identifier);
    fprintf('P1|msg|%s\n', e.message);
end

try
    [S2, F2, T2] = stft(sig, 32, 8, 4);
    fprintf('P2|stft-4pos|OK|sizeS=%s\n', mat2str(size(S2)));
catch e
    fprintf('P2|stft-4pos|ERR|%s\n', e.identifier);
end

try
    [S3, F3, T3] = stft(sig, 32, 8);
    fprintf('P3|stft-3pos|OK|sizeS=%s\n', mat2str(size(S3)));
catch e
    fprintf('P3|stft-3pos|ERR|%s\n', e.identifier);
end

try
    [S4, F4, T4] = stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32);
    fprintf('P4|stft-nameval|OK|sizeS=%s\n', mat2str(size(S4)));
catch e
    fprintf('P4|stft-nameval|ERR|%s\n', e.identifier);
end

disp('DONE');
