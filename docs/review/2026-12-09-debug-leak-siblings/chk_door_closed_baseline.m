function emit(tag, f)
try
    f();
    fprintf('%s|NO_ERROR\n', tag);
catch err
    fprintf('%s|ID=%s|MSG=%s\n', tag, err.identifier, err.message);
end
end

% Door-closed regression baseline on the frozen exe. One process, one pass.
% P1-A A1..A9
emit('A1_corr', @() corr('abc','def'));
emit('A2_histcounts', @() histcounts('abc'));
emit('A3_tsne', @() tsne('abc'));
emit('A4_boxplot', @() boxplot('abc'));
emit('A5_filter2_imagepos', @() filter2(1,'abc'));
emit('A6_filter2_kernelpos', @() filter2('abc',1));
emit('A7_histogram2_xpos', @() histogram2('abc','def'));
emit('A8_histogram2_ypos', @() histogram2(1,'def'));
emit('A9_sub2ind', @() sub2ind([2 2],1,'a'));
% P1-B reachable two (kept out of P1-A, same door-closed baseline)
emit('B1_qqplot', @() qqplot('abc'));
emit('B2_mvnrnd', @() mvnrnd('abc','abc'));
