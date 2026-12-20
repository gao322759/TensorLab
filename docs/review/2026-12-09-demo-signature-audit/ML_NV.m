% 独立复核 platform 报告的 stft 正确 name-value 形态（自采，不转引）
sig = cos(2*pi*5*(0:31)/32);

try
    S = stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32);
    fprintf('NV|hann32_ovl8_fft32|OK|size=%s|class=%s\n', mat2str(size(S)), class(S));
catch e
    fprintf('NV|hann32_ovl8_fft32|ERR|%s\n', e.identifier);
end

% 逐条缩小：去掉 FFTLength
try
    S2 = stft(sig, Window=hann(32), OverlapLength=8);
    fprintf('NV|hann32_ovl8|OK|size=%s\n', mat2str(size(S2)));
catch e
    fprintf('NV|hann32_ovl8|ERR|%s\n', e.identifier);
end

% 只给 Window
try
    S3 = stft(sig, Window=hann(32));
    fprintf('NV|hann32_only|OK|size=%s\n', mat2str(size(S3)));
catch e
    fprintf('NV|hann32_only|ERR|%s\n', e.identifier);
end

% 对照：数值 Window（我上次的错法之一）
try
    S4 = stft(sig, Window=32, OverlapLength=8, FFTLength=32);
    fprintf('NV|numeric_Window|OK|size=%s\n', mat2str(size(S4)));
catch e
    fprintf('NV|numeric_Window|ERR|%s\n', e.identifier);
end

% 对照：多传 SampleRate（我上次的错法之二）
try
    S5 = stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32, SampleRate=8);
    fprintf('NV|plus_SampleRate|OK|size=%s\n', mat2str(size(S5)));
catch e
    fprintf('NV|plus_SampleRate|ERR|%s\n', e.identifier);
end
disp('DONE');
