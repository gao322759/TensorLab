cells = {'c01_scalar','c02_row','c03_col','c04_mat2','c05_wide','c06_int32','c07_single','c08_complex','c09_inf','c10_nan','c11_char','c12_string','c13_cell','c14_disp_scalar','c15_disp_row','c16_disp_mat2','c17_var_scalar','c18_mat3neg','c19_empty','c20_logical','c21_div3','c22_negscalar','c23_expform','c24_struct','c25_stringarray','c26_cellnested','c27_long_scalar','c28_long_mat2','c29_long_wide','c30_compact_scalar','c31_compact_mat2','c32_loose_scalar','c33_mat5x2','c34_charrow','c35_int32_row','c36_single_row','c37_complex_col','c38_logical_row','c39_two_expr'};
for k = 1:numel(cells)
    fprintf('===BEGIN %s===\n', cells{k});
    format short;
    format loose;
    run([cells{k} '.m']);
    fprintf('===END %s===\n', cells{k});
end
fprintf('===DRIVER_DONE===\n');
