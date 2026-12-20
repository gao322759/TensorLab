% 对 3 个边界站点在 MATLAB R2026a 上实测（静态审计的实证补强）
% 1) imresize 3 位置式是否合法  2) istft 5 位置式是否合法  3) 对照 2 位置式
try
    a = imresize(rand(8, 8), 0.5, 'bilinear');
    fprintf('P|imresize3pos|OK|size=%s\n', mat2str(size(a)));
catch e
    fprintf('P|imresize3pos|ERR|%s\n', e.identifier);
end

sig = cos(2*pi*5*(0:31)/32);
try
    S = stft(sig, 32, 8, 4, 8);
    fprintf('P|stft5pos|OK|size=%s\n', mat2str(size(S)));
catch e
    fprintf('P|stft5pos|ERR|%s\n', e.identifier);
end

try
    S2 = stft(sig, 32);
    fprintf('P|stft2pos|OK|size=%s\n', mat2str(size(S2)));
    try
        r = istft(S2, 32);
        fprintf('P|istft2pos|OK|len=%d\n', numel(r));
    catch e
        fprintf('P|istft2pos|ERR|%s\n', e.identifier);
    end
    try
        r2 = istft(S2, 32, 8, 4, 8);
        fprintf('P|istft5pos|OK|len=%d\n', numel(r2));
    catch e
        fprintf('P|istft5pos|ERR|%s\n', e.identifier);
    end
catch e
    fprintf('P|stft2pos|ERR|%s\n', e.identifier);
end

% stft 的名称式写法（MATLAB 推荐形态）
try
    S3 = stft(sig, 32, Window=32, OverlapLength=8, FFTLength=4, SampleRate=8);
    fprintf('P|stft_nv|OK|size=%s\n', mat2str(size(S3)));
catch e
    fprintf('P|stft_nv|ERR|%s\n', e.identifier);
end
disp('DONE');
