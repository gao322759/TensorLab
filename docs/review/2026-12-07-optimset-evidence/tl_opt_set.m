disp('=== T0 which -all optimset ===');
which optimset -all

disp('=== T1 base: s = optimset ===');
s = optimset;
try
    fprintf('class=%s\n', class(s));
catch e
    fprintf('class: ERROR %s\n', e.message);
end
fprintf('isstruct=%d isempty=%d numel=%d\n', isstruct(s), isempty(s), numel(s));
fn = fieldnames(s);
fprintf('numel(fieldnames)=%d\n', numel(fn));
for i = 1:numel(fn)
    fprintf('  %2d %s\n', i, fn{i});
end
fprintf('isfield: TolFun=%d TolX=%d MaxIter=%d UseParallel=%d Bogus=%d\n', isfield(s,'TolFun'), isfield(s,'TolX'), isfield(s,'MaxIter'), isfield(s,'UseParallel'), isfield(s,'Bogus'));

disp('=== T2 scalar probes ===');
fprintf('numel(optimset)=%d isempty(optimset)=%d length=%d\n', numel(optimset), isempty(optimset), length(optimset));

disp('=== T3 merge ===');
try
    g = optimset(s, 'MaxIter', 123);
    gf = fieldnames(g);
    fprintf('[M1] numel(fields)=%d isempty=%d MaxIter=%.17g TolFun_isempty=%d\n', numel(gf), isempty(g), g.MaxIter, isempty(g.TolFun));
catch e
    fprintf('[M1] ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    h = optimset(s, 'TolFun', 1e-9, 'Display', 'off');
    fprintf('[M2] numel(fields)=%d TolFun=%.17g Display=%s\n', numel(fieldnames(h)), h.TolFun, h.Display);
catch e
    fprintf('[M2] ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    k = optimset(s, 'maxiter', 7);
    fprintf('[M3] lowercase: MaxIter=%.17g numel(fields)=%d\n', k.MaxIter, numel(fieldnames(k)));
catch e
    fprintf('[M3] ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== T4 no-base / edge ===');
try
    b1 = optimset('MaxIter', 50);
    fprintf('[N1] optimset(''MaxIter'',50): numel(fields)=%d MaxIter=%.17g\n', numel(fieldnames(b1)), b1.MaxIter);
catch e
    fprintf('[N1] ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    b2 = optimset('Display');
    fprintf('[N2] optimset(''Display''): ok numel(fields)=%d\n', numel(fieldnames(b2)));
catch e
    fprintf('[N2] optimset(''Display''): ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    b3 = optimset();
    fprintf('[N3] optimset(): numel(fields)=%d isempty=%d\n', numel(fieldnames(b3)), isempty(b3));
catch e
    fprintf('[N3] ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    b4 = optimset([]);
    fprintf('[N4] optimset([]): numel(fields)=%d isempty=%d\n', numel(fieldnames(b4)), isempty(b4));
catch e
    fprintf('[N4] ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== T5 bogus / odd pairs ===');
try
    b6 = optimset(s, 'Bogus', 1);
    fprintf('[B1] optimset(f,''Bogus'',1): no error, numel(fields)=%d\n', numel(fieldnames(b6)));
catch e
    fprintf('[B1] optimset(f,''Bogus'',1): ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    b7 = optimset(s, 'MaxIter');
    fprintf('[B2] optimset(f,''MaxIter''): ok, isempty=%d\n', isempty(b7.MaxIter));
catch e
    fprintf('[B2] optimset(f,''MaxIter''): ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== T6 optimget roundtrip ===');
try
    fprintf('[R1] isempty(optimget(optimset,''TolFun'')) = %d\n', isempty(optimget(optimset,'TolFun')));
catch e
    fprintf('[R1] ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    fprintf('[R2] isempty(optimget(optimset,''MaxIter'')) = %d\n', isempty(optimget(optimset,'MaxIter')));
catch e
    fprintf('[R2] ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    fprintf('[R3] optimget(optimset,''TolFun'',42) = %.17g\n', optimget(optimset,'TolFun',42));
catch e
    fprintf('[R3] ERROR id=%s msg=%s\n', e.identifier, e.message);
end
try
    fprintf('[R4] optimget(optimset(''MaxIter'',9),''MaxIter'') = %.17g\n', optimget(optimset('MaxIter',9),'MaxIter'));
catch e
    fprintf('[R4] ERROR id=%s msg=%s\n', e.identifier, e.message);
end

disp('=== END ===');
