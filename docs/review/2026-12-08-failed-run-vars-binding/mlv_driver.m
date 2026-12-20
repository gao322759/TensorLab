% mlv_driver.m -- MATLAB R2026a truth probe.
% Runs each case script in the base workspace (scripts share the caller workspace),
% catches the error, then dumps the surviving workspace so we can see exactly
% which variables assigned BEFORE the failing statement are still bound.
cases = {'v01_assign_then_undef_fn','v02_assign_then_undefined_var','v03_dim_mismatch','v04_error_first','v05_error_builtin','v06_struct_field','v07_echo_then_error','v08_comma_line','v09_if_block'};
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
    names = {'x','a','b','c','y','z','s','A','B','v','p','q','w1','ans'};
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
