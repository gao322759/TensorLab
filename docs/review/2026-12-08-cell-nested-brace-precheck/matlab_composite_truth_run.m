% Driver for composite probes (each case in its own file: MATLAB parses a whole
% script first, so one bad case would kill the batch).
% ASCII only. Run with: MATLAB.exe -batch "run('<this file>')"
thisDir = fileparts(mfilename('fullpath'));
fprintf('@MATLAB_VER %s\n', version);
names = {'m1_matrix_then_cells','m2_alternating'};
for i = 1:numel(names)
    fprintf('@CASE %s\n', names{i});
    try
        run(fullfile(thisDir, [names{i} '.m']));
    catch err
        fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
    end
end
fprintf('@DONE\n');
