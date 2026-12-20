% mlv5_driver.m -- MATLAB R2026a truth probe, round 5:
%   does `clear x` inside a failing script still delete an x that already existed
%   in the workspace before the script started?
x = 7;
fprintf('PRE x=%d\n', x);
fprintf('DRIVER_BEGIN\n');
fprintf('MATLAB_VERSION=%s\n', version);
fprintf('LOCALE=%s\n', get(0, 'Language'));
cname = 'v10_clear_then_error';
fprintf('=== CASE %s BEGIN ===\n', cname);
try
    run(fullfile(pwd, [cname '.m']));
    fprintf('RESULT=NO_ERROR\n');
catch ME
    msg = strrep(ME.message, sprintf('\n'), ' | ');
    fprintf('RESULT=ERROR\n');
    fprintf('ERR_ID=%s\n', ME.identifier);
    fprintf('ERR_MSG=%s\n', msg);
end
w = whos;
fprintf('WHOS_BEGIN\n');
for i = 1:numel(w)
    fprintf('W %s|%s|%s\n', w(i).name, w(i).class, mat2str(w(i).size));
end
fprintf('WHOS_END\n');
names = {'x','ans'};
for i = 1:numel(names)
    nm = names{i};
    if exist(nm, 'var')
        val = eval(nm);
        fprintf('VAL %s|%s|%s\n', nm, class(val), mat2str(val, 6));
    else
        fprintf('VAL %s|ABSENT\n', nm);
    end
end
fprintf('=== CASE %s END ===\n', cname);
fprintf('DRIVER_END\n');
