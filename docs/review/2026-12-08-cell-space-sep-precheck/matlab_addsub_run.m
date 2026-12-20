% MATLAB truth: plus/minus juxtaposition inside cell literal
thisDir = fileparts(mfilename('fullpath'));
names = {'t1_nospace','t3_bothspace','t4_mixed_len','t5_vars_frontsp','t6_vars_bothsp','t7_vars_nospace'};
fprintf('@MATLAB_VER %s\n', version);
for i = 1:numel(names)
    fprintf('@CASE %s\n', names{i});
    try
        run(fullfile(thisDir, [names{i} '.m']));
    catch err
        fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
    end
end
fprintf('@DONE\n');
