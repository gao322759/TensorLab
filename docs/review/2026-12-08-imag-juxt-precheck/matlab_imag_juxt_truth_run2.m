% MATLAB R2026a truth driver, part 2: the extra imaginary-juxtaposition grids
% requested for TL-L3-IMAG-JUXTAPOSITION (i9..i12).
% ASCII only. One case per file so a single syntax error cannot kill the batch.
thisDir = fileparts(mfilename('fullpath'));
fprintf('@MATLAB_VER %s\n', version);

names = { ...
    'i9_mat_one_minus2_star_i', ...
    'i10_mat_bracket_2i_and_2_space_i', ...
    'i11_vars_a_minus2_1_a_i', ...
    'i12_mat_one_minus2_i_space' ...
};

for k = 1:numel(names)
    fprintf('@CASE %s\n', names{k});
    try
        run(fullfile(thisDir, [names{k} '.m']));
    catch err
        fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
    end
end

fprintf('@DONE\n');
