function emit(tag, f)
try
    f();
    fprintf('%s|NO_ERROR\n', tag);
catch err
    fprintf('%s|ID=%s|MSG=%s\n', tag, err.identifier, err.message);
end
end

% A8: char in the Y position, numeric X -> should hit the other histogram2 conversion site
emit('A8_histogram2_chary', @() histogram2(1,'def'));
