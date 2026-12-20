function emit(tag, f)
% Emit identifier + message for a call that should hit the shared tensor entry.
try
    f();
    fprintf('%s|NO_ERROR\n', tag);
catch err
    fprintf('%s|ID=%s|MSG=%s\n', tag, err.identifier, err.message);
end
end

emit('corr_char', @() corr('abc'));
emit('outliers_char', @() outliers('abc'));
emit('histcounts_char', @() histcounts('abc'));
emit('sub2ind_char', @() sub2ind([2 2], 'a'));
