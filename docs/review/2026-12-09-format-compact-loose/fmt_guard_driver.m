cases = {'y01_compact_then_long','y02_loose_then_short'};
for k = 1:numel(cases)
    fprintf('===BEGIN %s===\n', cases{k});
    run([cases{k} '.m']);
    fprintf('===END %s===\n', cases{k});
end
fprintf('===DRIVER_DONE===\n');
