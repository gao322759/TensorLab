% mlv4_driver.m -- MATLAB R2026a truth probe, round 4:
%   v17: bare expression `2` before the error -> does ans survive, and with which value?
%   v18: is the `undefined variable` error raised before any statement runs (does disp(1) print)?
cases = {'v17_ans_then_error','v18_disp_then_undefined_var'};
fprintf('DRIVER_BEGIN\n');
fprintf('MATLAB_VERSION=%s\n', version);
fprintf('LOCALE=%s\n', get(0, 'Language'));
for k = 1:numel(cases)
    cname = cases{k};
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
    names = {'x','a','b','c','y','z','s','A','B','v','p','q','w1','z9','ans'};
    for i = 1:numel(names)
        nm = names{i};
        if exist(nm, 'var')
            val = eval(nm);
            fprintf('VAL %s|%s|%s\n', nm, class(val), mlv_fmt(val));
        else
            fprintf('VAL %s|ABSENT\n', nm);
        end
    end
    fprintf('=== CASE %s END ===\n', cname);
    clearvars -except cases k
end
fprintf('DRIVER_END\n');

function s = mlv_fmt(v)
    if ischar(v)
        s = ['''' v ''''];
    elseif isstring(v)
        s = ['"' char(v) '"'];
    elseif isnumeric(v) || islogical(v)
        s = mat2str(v, 6);
    else
        s = ['<' class(v) '>'];
    end
end
