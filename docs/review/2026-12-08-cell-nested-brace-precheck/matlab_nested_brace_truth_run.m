% Driver: each case lives in its own .m file, because MATLAB rejects a whole
% script at parse time -- one syntax-error case would otherwise kill the batch.
% ASCII only. Run with: MATLAB.exe -batch "run('<this file>')"
thisDir = fileparts(mfilename('fullpath'));
fprintf('@MATLAB_VER %s\n', version);
names = {'n1_var_brace_nospace','n1b_cell_var_brace_nospace','n2_comma_nested','n3_number_brace_nospace','n4_index_control'};
for i = 1:numel(names)
    fprintf('@CASE %s\n', names{i});
    try
        run(fullfile(thisDir, [names{i} '.m']));
    catch err
        fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
    end
end
fprintf('@DONE\n');
