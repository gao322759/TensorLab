% r13_checkcode.m -- static lint of the new r13 cross-run probes (does NOT run them, does not
% touch the TL exe). Only line numbers are printed, because checkcode messages are localized
% and would otherwise put non-ASCII into an otherwise ASCII-only evidence file.
files = {'cr_inner.m','tl_crossrun_A.m','tl_crossrun_B.m','tl_crossrun_C1.m','tl_crossrun_C2.m'};
for i = 1:numel(files)
    msgs = checkcode(files{i}, '-struct');
    ln = [];
    for k = 1:numel(msgs)
        ln(end+1) = msgs(k).line;
    end
    fprintf('CC|%s|n=%d|lines=%s\n', files{i}, numel(msgs), mat2str(ln));
end
fprintf('CC_DONE|%d\n', numel(files));
