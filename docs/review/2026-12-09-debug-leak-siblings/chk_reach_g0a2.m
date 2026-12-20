function emit(tag, f)
try
    f();
    fprintf('%s|NO_ERROR\n', tag);
catch err
    fprintf('%s|ID=%s|MSG=%s\n', tag, err.identifier, err.message);
end
end

% rewritten cells for the points whose first probe form was unreachable / malformed
emit('Q1_sub2ind_three', @() sub2ind([2 2],1,'a'));
emit('Q2_sub2ind_two', @() sub2ind([2 2],'a'));
emit('Q3_unifrnd_two', @() unifrnd('a','b'));
emit('Q4_mnrfit_xy', @() mnrfit([1;2;3],'abc'));
emit('Q5_ismembertol_numchar', @() ismembertol(1,'abc'));
emit('Q6_ind2sub_numchar', @() ind2sub([2 2],1,'a'));
