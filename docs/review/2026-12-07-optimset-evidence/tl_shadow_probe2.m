s = optimset();
fprintf('call with parens: numel=%d hasMarker=%d\n', numel(fieldnames(s)), isfield(s,'MarkerX'));
t = optimset;
fprintf('call without parens: numel=%d hasMarker=%d\n', numel(fieldnames(t)), isfield(t,'MarkerX'));
disp('=== END ===');
