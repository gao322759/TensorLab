function emit(tag, f)
% G-0a style probe: does this call reach the shared tensor conversion with a char input?
try
    f();
    fprintf('%s|NO_ERROR\n', tag);
catch err
    fprintf('%s|ID=%s|MSG=%s\n', tag, err.identifier, err.message);
end
end

emit('P01_corr', @() corr('abc','def'));
emit('P02_histcounts', @() histcounts('abc'));
emit('P03_tsne', @() tsne('abc'));
emit('P04_mnrfit', @() mnrfit('abc','abc'));
emit('P05_boxplot', @() boxplot('abc'));
emit('P06_ind2sub', @() ind2sub([2 2], 'a'));
emit('P07_ismembertol', @() ismembertol('abc','def'));
emit('P08_filter2', @() filter2(1,'abc'));
emit('P09_histogram2', @() histogram2('abc','def'));
emit('P10_qqplot', @() qqplot('abc'));
emit('P11_mvnrnd', @() mvnrnd('abc','abc'));
emit('P12_distribution_random', @() unifrnd('abc'));
