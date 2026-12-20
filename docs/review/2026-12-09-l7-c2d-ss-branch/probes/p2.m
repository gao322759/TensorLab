try
    x = 1;
catch err
    x = 2;
end
fprintf('TRYCATCH_OK x=%d\n', x);
