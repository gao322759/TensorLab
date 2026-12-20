% Name-Value 名存在性逐格探 + 位置式容量上限 + 值约束陷阱（自采）
s256 = cos(2*pi*5*(0:255)/256);
s64  = cos(2*pi*5*(0:63)/64);
s32  = cos(2*pi*5*(0:31)/32);

% --- A. 名存在性：stft(x, name, []) 用错误 ID 说话 ---
names = {"Window","OverlapLength","FFTLength","FrequencyRange","SampleRate","SampleRateX"};
for i = 1:numel(names)
    nm = names{i};
    try
        if strcmp(nm,"Window")
            stft(s256, Window=[]);
        elseif strcmp(nm,"OverlapLength")
            stft(s256, OverlapLength=[]);
        elseif strcmp(nm,"FFTLength")
            stft(s256, FFTLength=[]);
        elseif strcmp(nm,"FrequencyRange")
            stft(s256, FrequencyRange=[]);
        else
            stft(s256, SampleRate=[]);
        end
        fprintf('NAME|%s|NOERROR\n', nm);
    catch e
        fprintf('NAME|%s|%s\n', nm, e.identifier);
    end
end

% --- B. 位置式容量上限（256 点信号，排除长度干扰）---
try
    S = stft(s256,32); fprintf('CAP|sig256_pos1|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('CAP|sig256_pos1|ERR|%s\n', e.identifier);
end
try
    S = stft(s256,32,8); fprintf('CAP|sig256_pos2|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('CAP|sig256_pos2|ERR|%s\n', e.identifier);
end
try
    S = stft(s256,32,8,4); fprintf('CAP|sig256_pos3|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('CAP|sig256_pos3|ERR|%s\n', e.identifier);
end
try
    S = stft(s256,32,8,4,8); fprintf('CAP|sig256_pos4|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('CAP|sig256_pos4|ERR|%s\n', e.identifier);
end

% --- C. 值约束陷阱：64 点信号 + 1 个位置式值 ---
try
    S = stft(s64,32); fprintf('TRAP|sig64_pos1|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('TRAP|sig64_pos1|ERR|%s\n', e.identifier);
end

% --- D. FFTLength >= WindowLength 值约束 ---
try
    S = stft(s256, Window=hann(32), OverlapLength=8, FFTLength=16);
    fprintf('VALUE|fft16_lt_win32|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('VALUE|fft16_lt_win32|ERR|%s\n', e.identifier);
end

% --- E. 采样率只能位置式第 2 参 ---
try
    S = stft(s256, 8); fprintf('FS|pos2_fs8|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('FS|pos2_fs8|ERR|%s\n', e.identifier);
end
try
    S = stft(s256, 8, Window=hann(32), OverlapLength=8, FFTLength=32);
    fprintf('FS|pos2_fs8_plus_nv|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('FS|pos2_fs8_plus_nv|ERR|%s\n', e.identifier);
end
disp('DONE');
