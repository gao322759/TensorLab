% cr_inner.m -- the ONLY action performed inside one cross-run step: emit one Display warning.
% Used identically by state A (bare) and state B (confound), so the inner step itself can never
% explain any A/B difference.
warning('cr:one','cross run msg');
fprintf('INNER|hit\n');
