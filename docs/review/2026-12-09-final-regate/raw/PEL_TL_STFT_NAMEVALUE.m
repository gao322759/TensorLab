% platform-eng-lead 探针：TL 侧 stft/istft 是否支持 MATLAB 的 name-value 形态
% 用途：Leader 05:48 裁定 demo 必须改成 name-value 形式；但若 TL 不支持该形态，
%       改完就会「MATLAB 侧通了、TL 侧坏了」——必须先测清楚再让人动手
sig = sin(2*pi*5*(0:63)/64);

fprintf('--- TL-1: 位置式 5 参（demo 现用法）---\n');
try
    [S1, F1, T1] = stft(sig, 32, 8, 4, 8);
    fprintf('TL1|stft-5pos|OK|sizeS=%s\n', mat2str(size(S1)));
catch e
    fprintf('TL1|stft-5pos|ERR|%s\n', e.identifier);
end

fprintf('--- TL-2: name-value 3 个（拟改用法，comma-equals）---\n');
try
    [S2, F2, T2] = stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32);
    fprintf('TL2|stft-nv3|OK|sizeS=%s\n', mat2str(size(S2)));
catch e
    fprintf('TL2|stft-nv3|ERR|%s\n', e.identifier);
end

fprintf('--- TL-3: name-value 字符串形式 ---\n');
try
    [S3, F3, T3] = stft(sig, 'Window', hann(32), 'OverlapLength', 8, 'FFTLength', 32);
    fprintf('TL3|stft-nvstr|OK|sizeS=%s\n', mat2str(size(S3)));
catch e
    fprintf('TL3|stft-nvstr|ERR|%s\n', e.identifier);
end

fprintf('--- TL-4: 位置式 x + 1 值 ---\n');
try
    [S4, F4, T4] = stft(sig, 32);
    fprintf('TL4|stft-1val|OK|sizeS=%s\n', mat2str(size(S4)));
catch e
    fprintf('TL4|stft-1val|ERR|%s\n', e.identifier);
end

disp('DONE');
