names = {'anova1','convn','dct','idct','findpeaks','imcrop','kaiser','kalman','kruskalwallis','mle','rectwin','zscore'};
for i = 1:numel(names)
    fprintf('=== %s ===\n', names{i});
    w = which(names{i}, '-all');
    if isempty(w)
        fprintf('  (none)\n');
    else
        for j = 1:numel(w)
            fprintf('  %s\n', w{j});
        end
    end
end
fprintf('=== END ===\n');
