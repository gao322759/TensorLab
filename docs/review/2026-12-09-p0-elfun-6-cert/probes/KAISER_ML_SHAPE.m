% 根因判定专用：区分「形状/数量不匹配」与「Nyquist 端点」
% 全部 4 边 + 2 幅度，只改最后一个边是否等于 fs/2
fs = 2;
dev2 = [0.01 0.001];
a2 = [1 0];

cases = { ...
    '[0 0.2 0.3 0.9]', '4edge+2mag, last=0.9 (<fs/2)'; ...
    '[0 0.2 0.3 1]',   '4edge+2mag, last=1.0 (==fs/2)'; ...
    '[0 0.2 0.3 0.999]', '4edge+2mag, last=0.999 (<fs/2)'; ...
    '[0 0.2 0.3 1.1]', '4edge+2mag, last=1.1 (>fs/2)'; ...
};

for k = 1:size(cases, 1)
    fl = str2double(strrep(strrep(strrep(cases{k,1}, '[', ''), ']', ''), '  ', ' '));
    parts = strsplit(strtrim(strrep(strrep(cases{k,1}, '[', ''), ']', '')));
    f = zeros(1, numel(parts));
    for j = 1:numel(parts)
        f(j) = str2double(parts{j});
    end
    try
        [n, Wn, beta, ftype] = kaiserord(f, a2, dev2, fs);
        fprintf('SHAPE|%s|OK|n=%.17g|beta=%.17g|ftype=%s\n', cases{k,2}, n, beta, ftype);
    catch e
        fprintf('SHAPE|%s|ERR|%s\n', cases{k,2}, e.identifier);
    end
end

% 3 幅度 + 4 边（若 MATLAB 要求 numel(a)=numel(f)/2+1，这才「数量匹配」）
try
    [n3, w3, b3, f3] = kaiserord([0 0.2 0.4 0.6 1], [1 0 1], [0.01 0.001 0.01], 2);
    fprintf('SHAPE|5edge+3mag|OK|n=%.17g\n', n3);
catch e
    fprintf('SHAPE|5edge+3mag|ERR|%s\n', e.identifier);
end

% 1 边 + 1 幅度 vs 2 边 + 2 幅度
try
    [n4, ~, b4] = kaiserord([0.2 0.3], 1, 0.01, 2);
    fprintf('SHAPE|2edge+1mag|OK|n=%.17g\n', n4);
catch e
    fprintf('SHAPE|2edge+1mag|ERR|%s\n', e.identifier);
end

disp('DONE');
