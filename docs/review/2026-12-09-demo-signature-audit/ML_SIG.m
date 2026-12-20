% 自动生成：MATLAB R2026a 侧签名核对（不执行 demo，只取 nargin/nargout/exist 与 help 头）
names = {'anova1', 'bode', 'bwdist', 'bwlabel', 'c2d', 'chi2pdf', 'convn', 'czt', 'dct', 'dlqr', 'edge', 'fcdf', 'fir2', 'fmincon', 'fminsearch', 'freqs', 'ga', 'glmfit', 'goertzel', 'histeq', 'idct', 'imcrop', 'imdilate', 'imquantize', 'imresize', 'imrotate', 'intlinprog', 'istft', 'kaiserord', 'kalman', 'kruskalwallis', 'lsqlin', 'lsqnonneg', 'margin', 'mat2gray', 'medfilt2', 'minreal', 'mle', 'nichols', 'nlinfit', 'particleswarm', 'patternsearch', 'pca', 'pspectrum', 'simulannealbnd', 'ss2zp', 'ssdata', 'stft', 'tfdata', 'upfirdn', 'xcorr', 'zp2ss'};
for i = 1:numel(names)
    nm = names{i};
    try, e = exist(nm); catch, e = -1; end
    try, ni = nargin(nm); catch, ni = NaN; end
    try, no = nargout(nm); catch, no = NaN; end
    fprintf('SIG|%s|exist=%d|nargin=%d|nargout=%d\n', nm, e, ni, no);
    try
        h = help(nm);
        hl = strsplit(h, newline);
        k = 0;
        for j = 1:numel(hl)
            s = strtrim(hl{j});
            if isempty(s), continue; end
            fprintf('HELP|%s|%s\n', nm, s);
            k = k + 1;
            if k >= 6, break; end
        end
    catch
        fprintf('HELP|%s|(help failed)\n', nm);
    end
end
disp('DONE');
