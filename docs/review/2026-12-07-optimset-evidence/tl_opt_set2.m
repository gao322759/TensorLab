disp('=== U1 GradObj alias ===');
try
    g = optimset('GradObj', 'on');
    fn = fieldnames(g);
    fprintf('numel=%d names=', numel(fn));
    for i=1:numel(fn), fprintf('%s ', fn{i}); end
    fprintf('\n');
catch e
    fprintf('ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== U2 oldopts with unknown field ===');
try
    g2 = optimset(struct('Bogus', 1));
    fprintf('numel(fields)=%d\n', numel(fieldnames(g2)));
catch e
    fprintf('ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== U3 oldopts keeps fields ===');
try
    g3 = optimset(struct('TolX', 1e-8, 'MaxIter', 33));
    fn3 = fieldnames(g3);
    fprintf('numel=%d TolX_isempty=%d MaxIter_isempty=%d\n', numel(fn3), isempty(g3.TolX), isempty(g3.MaxIter));
catch e
    fprintf('ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== U4 single string form ===');
try
    g4 = optimset('TolX');
    fprintf('ok numel=%d\n', numel(fieldnames(g4)));
catch e
    fprintf('ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== U5 merge keeps base + adds ===');
try
    g5 = optimset(optimset('MaxIter', 5), 'TolX', 1e-4);
    fn5 = fieldnames(g5);
    fprintf('numel=%d MaxIter=%.17g TolX=%.17g\n', numel(fn5), g5.MaxIter, g5.TolX);
catch e
    fprintf('ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== U6 optimget(optimset,''TolX'',default) ===');
try
    fprintf('optimget(optimset,''TolX'',9) = %.17g\n', optimget(optimset, 'TolX', 9));
catch e
    fprintf('ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== U7 class of set value ===');
try
    g7 = optimset('Display', 'off');
    fprintf('Display class=%s\n', class(g7.Display));
catch e
    fprintf('ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== END ===');
