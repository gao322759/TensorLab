try
    v = 'abc' + 0;
    fprintf('P1 OK cls=[%s]\n', class(v));
    disp(v)
catch e
    fprintf('P1 ID=[%s]\n', e.identifier);
    fprintf('P1 MSG=[%s]\n', e.message);
end
try
    v = 'a' * 2;
    fprintf('P2 OK cls=[%s]\n', class(v));
    disp(v)
catch e
    fprintf('P2 ID=[%s]\n', e.identifier);
    fprintf('P2 MSG=[%s]\n', e.message);
end
try
    v = double('abc');
    fprintf('P3 OK cls=[%s]\n', class(v));
    disp(v)
catch e
    fprintf('P3 ID=[%s]\n', e.identifier);
    fprintf('P3 MSG=[%s]\n', e.message);
end
try
    v = sum('abc');
    fprintf('P4 OK cls=[%s]\n', class(v));
    disp(v)
catch e
    fprintf('P4 ID=[%s]\n', e.identifier);
    fprintf('P4 MSG=[%s]\n', e.message);
end
