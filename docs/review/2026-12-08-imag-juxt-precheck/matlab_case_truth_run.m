% MATLAB R2026a truth driver for the t-case scripts that build a line from
% several fprintf chunks (no trailing newline). Ground truth = running the very
% same script files under MATLAB, so line structure is MATLAB's, not ours.
% ASCII only. One case per file so a single syntax error cannot kill the batch.
thisDir = fileparts(mfilename('fullpath'));
parentDir = fileparts(thisDir);
caseDir = fullfile(parentDir, '2026-12-08-cell-space-sep-precheck');
fprintf('@MATLAB_VER %s\n', version);
fprintf('@CASEDIR %s\n', caseDir);

names = { ...
    't1_nospace', ...
    't3_bothspace', ...
    't4_mixed_len', ...
    't5_vars_frontsp', ...
    't6_vars_bothsp', ...
    't7_vars_nospace', ...
    't8_cell_imag' ...
};

for k = 1:numel(names)
    fprintf('@CASE %s\n', names{k});
    try
        run(fullfile(caseDir, [names{k} '.m']));
    catch err
        fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
    end
end

fprintf('@DONE\n');
