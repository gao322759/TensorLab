% MATLAB truth for cell space-separated literal precheck
thisDir = fileparts(mfilename('fullpath'));
names = {'s1_min_two','s2_three','s3_space_rows','s4_strings','s5_nested','s6_mixed_sep','s7_ragged','s8_unary_minus','s9_unary_plus','s10_colon','s11_comma_rows','s12_brace_jux'};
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
