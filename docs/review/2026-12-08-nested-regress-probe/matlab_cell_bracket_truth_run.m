% MATLAB R2026a truth for the "[matrix] element after another element in a cell
% literal" probes discovered during the 06:55 GO batch (m2 family).
% ASCII only; one case per file so a syntax error cannot kill the batch.
thisDir = fileparts(mfilename('fullpath'));
fprintf('@MATLAB_VER %s\n', version);

probes = { ...
    'p2_nested_then_matrix', ...
    'p3_nested_then_bracket3', ...
    'p5_full_m2', ...
    'p8_num_then_matrix', ...
    'p9_str_then_matrix', ...
    'p10_matrix_then_matrix', ...
    'p11_num_then_bracket1' ...
};

for k = 1:numel(probes)
    fprintf('@CASE %s\n', probes{k});
    try
        run(fullfile(thisDir, [probes{k} '.m']));
    catch err
        fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
    end
end

% full m2 file from the nested-brace precheck directory
parentDir = fileparts(thisDir);
m2 = fullfile(parentDir, '2026-12-08-cell-nested-brace-precheck', 'm2_alternating.m');
fprintf('@CASE m2_alternating_file\n');
try
    run(m2);
catch err
    fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
end

fprintf('@DONE\n');
