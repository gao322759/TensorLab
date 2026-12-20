s = optimset;
fn = fieldnames(s);
fprintf('numel(fieldnames)=%d\n', numel(fn));
fprintf('has MarkerX=%d\n', isfield(s,'MarkerX'));
disp('=== END ===');
