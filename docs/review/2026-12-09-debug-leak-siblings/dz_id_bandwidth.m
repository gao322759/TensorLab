try
    bandwidth('a')
catch e
    fprintf('ID=[%s]\n', e.identifier);
    fprintf('MSG=[%s]\n', e.message);
end
