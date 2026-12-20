format compact;
cases = {'s01_scalar','s02_mat2','s03_pi','s04_row','s05_tiny','s06_assign','s07_two_blocks'};
for k = 1:numel(cases)
    fprintf('===BEGIN %s===\n', cases{k});
    run([cases{k} '.m']);
    fprintf('===END %s===\n', cases{k});
end
fprintf('===DRIVER_DONE===\n');
