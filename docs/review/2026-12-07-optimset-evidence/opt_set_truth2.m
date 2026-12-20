fprintf('=== S4b no-base / edge forms (try-guarded) ===\n');
try
    b2 = optimset('Display');
    fprintf('[N2] optimset(''Display'') -> ok numel(fields)=%d isempty=%d\n', numel(fieldnames(b2)), isempty(b2));
catch err
    fprintf('[N2] optimset(''Display'') -> ERROR id=%s\n', err.identifier);
    fprintf('     msg: %s\n', err.message);
end
try
    b3 = optimset();
    fprintf('[N3] optimset() -> ok numel(fields)=%d isempty=%d\n', numel(fieldnames(b3)), isempty(b3));
catch err
    fprintf('[N3] optimset() -> ERROR id=%s msg=%s\n', err.identifier, err.message);
end
try
    b4 = optimset([]);
    fprintf('[N4] optimset([]) -> ok numel(fields)=%d isempty=%d\n', numel(fieldnames(b4)), isempty(b4));
catch err
    fprintf('[N4] optimset([]) -> ERROR id=%s msg=%s\n', err.identifier, err.message);
end
try
    b5 = optimset(struct('MaxIter', 10));
    fprintf('[N5] optimset(struct(''MaxIter'',10)) -> ok numel(fields)=%d MaxIter=%.17g TolFun empty=%d\n', numel(fieldnames(b5)), b5.MaxIter, isempty(b5.TolFun));
catch err
    fprintf('[N5] optimset(struct(...)) -> ERROR id=%s msg=%s\n', err.identifier, err.message);
end

fprintf('\n=== S5 bogus field ===\n');
f = optimset;
fn = fieldnames(f);
lastwarn('');
try
    b6 = optimset(f, 'Bogus', 1);
    fprintf('[B1] optimset(f,''Bogus'',1) -> no error; numel(fields)=%d has Bogus=%d Bogus=%.17g\n', numel(fieldnames(b6)), isfield(b6,'Bogus'), b6.Bogus);
catch err
    fprintf('[B1] optimset(f,''Bogus'',1) -> ERROR id=%s\n', err.identifier);
    fprintf('     msg: %s\n', err.message);
end
[wmsg, wid] = lastwarn;
fprintf('[B1] lastwarn id=%s\n', wid);

fprintf('\n=== S5b odd pair count ===\n');
try
    b7 = optimset(f, 'MaxIter');
    fprintf('[B2] optimset(f,''MaxIter'') -> ok value isempty=%d\n', isempty(b7.MaxIter));
catch err
    fprintf('[B2] optimset(f,''MaxIter'') -> ERROR id=%s msg=%s\n', err.identifier, err.message);
end

fprintf('\n=== S6 optimget roundtrip ===\n');
fprintf('[R1] isempty(optimget(optimset,''TolFun'')) = %d\n', isempty(optimget(optimset,'TolFun')));
fprintf('[R2] isempty(optimget(optimset,''MaxIter'')) = %d\n', isempty(optimget(optimset,'MaxIter')));
fprintf('[R3] optimget(optimset,''TolFun'',42) = %.17g\n', optimget(optimset,'TolFun',42));
fprintf('[R4] optimget(optimset(''MaxIter'',9),''MaxIter'') = %.17g\n', optimget(optimset('MaxIter',9),'MaxIter'));
fprintf('\n=== END ===\n');
