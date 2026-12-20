format compact;
cases = {'x01_display','x02_disp','x03_fprintf'};
for k = 1:numel(cases)
    fprintf('===BEGIN %s===\n', cases{k});
    run([cases{k} '.m']);
    fprintf('===END %s===\n', cases{k});
end
fprintf('===DRIVER_DONE===\n');
