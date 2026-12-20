ids = {'anova1-boundary-4','convn-abnormal-6','dct-abnormal-7','findpeaks-abnormal-6','findpeaks-boundary-5','idct-abnormal-7','imcrop-abnormal-7','kaiser-abnormal-7','kalman-boundary-4','kalman-boundary-5','kalman-normal-1','kalman-normal-2','kruskalwallis-boundary-4','mle-abnormal-7','rectwin-abnormal-7','zscore-abnormal-6'};
files = {'c01.m','c02.m','c03.m','c04.m','c05.m','c06.m','c07.m','c08.m','c09.m','c10.m','c11.m','c12.m','c13.m','c14.m','c15.m','c16.m'};
d = 'C:\Users\admin\AppData\Local\Temp\tl-probe\nonarity';
fid = fopen(fullfile(d, 'ml_nonarity_result.txt'), 'w', 'n', 'UTF-8');
for k = 1:numel(files)
    fprintf(fid, '=== %s ===\n', ids{k});
    try
        evalc('run(fullfile(d, files{k}));');
        fprintf(fid, 'OK\n');
    catch err
        fprintf(fid, 'ERR id=%s\n', err.identifier);
        fprintf(fid, 'MSG=%s\n', strrep(err.message, char(10), ' '));
    end
end
fprintf(fid, '=== END ===\n');
fclose(fid);