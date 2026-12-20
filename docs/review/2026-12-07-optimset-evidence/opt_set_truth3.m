f = optimset;
fn = fieldnames(f);

fprintf('=== E1 oldopts with unknown field ===\n');
try
    g = optimset(struct('Bogus',1));
    gf = fieldnames(g);
    fprintf('numel(fields)=%d has Bogus=%d Bogus_pos=%d\n', numel(gf), any(strcmp(gf,'Bogus')), find(strcmp(gf,'Bogus')));
catch err
    fprintf('ERROR id=%s\n     msg=%s\n', err.identifier, err.message);
end

fprintf('\n=== E2 duplicate name in pairs ===\n');
g2 = optimset(f, 'TolX', 1, 'TolX', 2);
fprintf('numel(fields)=%d TolX=%.17g count_TolX=%d\n', numel(fieldnames(g2)), g2.TolX, sum(strcmp(fieldnames(g2),'TolX')));

fprintf('\n=== E3 uppercase name storage ===\n');
g3 = optimset(f, 'MAXITER', 7);
gf3 = fieldnames(g3);
fprintf('has MaxIter=%d has MAXITER=%d numel=%d\n', any(strcmp(gf3,'MaxIter')), any(strcmp(gf3,'MAXITER')), numel(gf3));
fprintf('MaxIter value=%.17g\n', g3.MaxIter);

fprintf('\n=== E4 odd trailing name ===\n');
try
    g4 = optimset('MaxIter', 50, 'TolX');
    fprintf('ok numel=%d\n', numel(fieldnames(g4)));
catch err
    fprintf('ERROR id=%s\n     msg=%s\n', err.identifier, err.message);
end

fprintf('\n=== E5 legacy alias GradObj ===\n');
try
    g5 = optimset(f, 'GradObj', 'on');
    gf5 = fieldnames(g5);
    fprintf('numel=%d has GradObj=%d has SpecifyObjectiveGradient=%d\n', numel(gf5), any(strcmp(gf5,'GradObj')), any(strcmp(gf5,'SpecifyObjectiveGradient')));
catch err
    fprintf('ERROR id=%s msg=%s\n', err.identifier, err.message);
end

fprintf('\n=== E6 class of set values ===\n');
g6 = optimset(f, 'TolFun', 1e-9, 'Display', 'off', 'MaxIter', 200, 'UseParallel', true);
fprintf('TolFun class=%s Display class=%s MaxIter class=%s UseParallel class=%s\n', class(g6.TolFun), class(g6.Display), class(g6.MaxIter), class(g6.UseParallel));

fprintf('\n=== E7 oldopts keeps order + appended unknown position ===\n');
o = struct('TolX', 1e-8, 'MaxIter', 33);
g7 = optimset(o);
gf7 = fieldnames(g7);
fprintf('numel=%d first5=%s,%s,%s,%s,%s TolX=%.17g MaxIter=%.17g\n', numel(gf7), gf7{1}, gf7{2}, gf7{3}, gf7{4}, gf7{5}, g7.TolX, g7.MaxIter);

fprintf('\n=== E8 single string form ===\n');
try
    g8 = optimset('TolX');
    fprintf('optimset(''TolX'') ok numel=%d\n', numel(fieldnames(g8)));
catch err
    fprintf('optimset(''TolX'') ERROR id=%s\n', err.identifier);
    fprintf('     msg=%s\n', err.message);
end

fprintf('\n=== E9 optimset(f,''Display'',''off'') then optimget ===\n');
fprintf('optimget(optimset(''Display'',''off''),''Display'') = %s\n', optimget(optimset('Display','off'), 'Display'));
fprintf('isempty(optimget(optimset(''Display'',''off''),''TolX'')) = %d\n', isempty(optimget(optimset('Display','off'), 'TolX')));
fprintf('\n=== END ===\n');
