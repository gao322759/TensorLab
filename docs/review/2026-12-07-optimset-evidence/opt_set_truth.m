fprintf('=== S0 which -all optimset ===\n');
which optimset -all

fprintf('\n=== S1 base: f = optimset ===\n');
f = optimset;
fprintf('class=%s isstruct=%d isempty=%d numel=%d size=[%s]\n', class(f), isstruct(f), isempty(f), numel(f), num2str(size(f)));
fn = fieldnames(f);
fprintf('numel(fieldnames)=%d\n', numel(fn));
for i = 1:numel(fn)
    v = f.(fn{i});
    fprintf('  %2d %-14s size=[%s] class=%-8s isempty=%d\n', i, fn{i}, num2str(size(v)), class(v), isempty(v));
end

fprintf('\n=== S2 scalar probes on base ===\n');
fprintf('numel(optimset)=%d\n', numel(optimset));
fprintf('isempty(optimset)=%d\n', isempty(optimset));
fprintf('size(optimset) = [%s]\n', num2str(size(optimset)));
fprintf('length(optimset)=%d\n', length(optimset));

fprintf('\n=== S3 merge cases ===\n');
g = optimset(f, 'MaxIter', 123);
fprintf('[M1] optimset(f,''MaxIter'',123): numel(fields)=%d isempty=%d value=%.17g\n', numel(fieldnames(g)), isempty(g), g.MaxIter);
d1 = fieldnames(g); same = strcmp(d1, fn); fprintf('     field order identical to base = %d (all=%d)\n', isequal(d1, fn), all(same));
fprintf('     TolFun still empty = %d, Display empty = %d\n', isempty(g.TolFun), isempty(g.Display));

h = optimset(f, 'TolFun', 1e-9, 'Display', 'off');
fprintf('[M2] two pairs: TolFun=%.17g Display=%s numel(fields)=%d order same=%d\n', h.TolFun, h.Display, numel(fieldnames(h)), isequal(fieldnames(h), fn));

i2 = optimset(f, 'maxiter', 7);
fprintf('[M3] lowercase name: MaxIter=%.17g (name matched case-insensitively), fields=%d order same=%d\n', i2.MaxIter, numel(fieldnames(i2)), isequal(fieldnames(i2), fn));

fprintf('\n=== S4 no-base forms ===\n');
b1 = optimset('MaxIter', 50);
fprintf('[N1] optimset(''MaxIter'',50): numel(fields)=%d isempty=%d MaxIter=%.17g TolFun empty=%d order same=%d\n', numel(fieldnames(b1)), isempty(b1), b1.MaxIter, isempty(b1.TolFun), isequal(fieldnames(b1), fn));
b2 = optimset('Display');
fprintf('[N2] optimset(''Display''): numel(fields)=%d isempty=%d Display empty=%d\n', numel(fieldnames(b2)), isempty(b2), isempty(b2.Display));
b3 = optimset();
fprintf('[N3] optimset(): numel(fields)=%d isempty=%d\n', numel(fieldnames(b3)), isempty(b3));
b4 = optimset([]);
fprintf('[N4] optimset([]): numel(fields)=%d isempty=%d\n', numel(fieldnames(b4)), isempty(b4));
b5 = optimset(struct('MaxIter', 10));
fprintf('[N5] optimset(struct(''MaxIter'',10)): numel(fields)=%d MaxIter=%.17g TolFun empty=%d\n', numel(fieldnames(b5)), b5.MaxIter, isempty(b5.TolFun));

fprintf('\n=== S5 bogus field ===\n');
try
    b6 = optimset(f, 'Bogus', 1);
    fprintf('[B1] optimset(f,''Bogus'',1) -> no error; numel(fields)=%d has Bogus=%d Bogus=%.17g\n', numel(fieldnames(b6)), isfield(b6,'Bogus'), b6.Bogus);
catch err
    fprintf('[B1] optimset(f,''Bogus'',1) -> ERROR id=%s msg=%s\n', err.identifier, err.message);
end

fprintf('\n=== S6 optimget roundtrip ===\n');
fprintf('[R1] optimget(optimset,''TolFun'') isempty=%d\n', isempty(optimget(optimset,'TolFun')));
fprintf('[R2] optimget(optimset,''MaxIter'') isempty=%d\n', isempty(optimget(optimset,'MaxIter')));
fprintf('[R3] optimget(optimset,''TolFun'',42) = %.17g\n', optimget(optimset,'TolFun',42));
fprintf('[R4] optimget(optimset(''MaxIter'',9),''MaxIter'') = %.17g\n', optimget(optimset('MaxIter',9),'MaxIter'));
fprintf('\n=== END ===\n');
