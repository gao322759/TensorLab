% MATLAB truth: imaginary-literal juxtaposition (matrix vs cell)
thisDir = fileparts(mfilename('fullpath'));
names = {'t8_cell_imag','t9_mat_imag'};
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
