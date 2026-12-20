try
    v = cross([1 2 3],[4 5 6],1);
    fprintf('OK\n');
    fprintf('shape=[%d %d]\n', size(v,1), size(v,2));
    fprintf('cls=[%s]\n', class(v));
    disp(v)
catch e
    fprintf('ID=[%s]\n', e.identifier);
    fprintf('MSG=[%s]\n', e.message);
end
