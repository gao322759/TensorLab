function emit(tag, f)
try
    f();
    fprintf('%s|NO_ERROR\n', tag);
catch err
    fprintf('%s|ID=%s|MSG=%s\n', tag, err.identifier, err.message);
end
end

% A6: char in the FILTER position, numeric image -> should hit the other filter2 conversion site
emit('A6_filter2_charfilter', @() filter2('abc',1));
