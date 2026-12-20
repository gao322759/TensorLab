% t1_int16_poisson_matrix.m -- R2026a truth for imnoise(X,'poisson') with int16 X.
% Read-only probe: calls imnoise, prints facts. Fits nothing, assumes nothing.
% Fitting set = HOLD_OUT=N cells; hold-out set = HOLD_OUT=Y cells (declared BEFORE running).
% 3 reps per cell with the SAME seed => "same input, same seed" reproducibility test.
fprintf('T1 begin\n');
fprintf('T1 version=%s computer=%s\n', version, computer);
fprintf('T1 fitting_set=s0,s1to9_3x3,s1000,s32767,sNeg32768,sNeg1\n');
fprintf('T1 holdout_set=s42,s12345,sMix2x5\n');

names = {'s0','s1to9_3x3','s1000','s32767','sNeg32768','sNeg1','s42','s12345','sMix2x5'};
vals = { int16(0), int16(reshape(1:9,3,3)), int16(1000), int16(32767), int16(-32768), int16(-1), ...
         int16(42), int16(12345), int16(reshape([-5 0 7 100 -300 12345 -32768 32767 3 -2],2,5)) };
holdout = {'N','N','N','N','N','N','Y','Y','Y'};

for k = 1:numel(vals)
    x = vals{k};
    for rep = 1:3
        rng(20261211);
        lastwarn('');
        J = imnoise(x, 'poisson');
        [wm, wid] = lastwarn;
        v = double(J(:));
        fprintf('T1 CELL name=%s HOLD_OUT=%s rep=%d size=%s class=%s outsize=%s outclass=%s mean=%.17g std=%.17g min=%.17g max=%.17g warn_msg=[%s] warn_id=[%s]\n', ...
            names{k}, holdout{k}, rep, mat2str(size(x)), class(x), mat2str(size(J)), class(J), ...
            mean(v), std(v), min(v), max(v), wm, wid);
    end
end
fprintf('T1 int16 block done\n');

% Controls: the same amplitudes as DOUBLE input, so that int16-path vs double-path
% can be compared on identical numbers.
cnames = {'d0','d1to9_3x3','d1000','d32767'};
cvals = { 0, reshape(1:9,3,3), 1000, 32767 };
for k = 1:numel(cvals)
    x = cvals{k};
    for rep = 1:3
        rng(20261211);
        lastwarn('');
        J = imnoise(x, 'poisson');
        [wm, wid] = lastwarn;
        v = double(J(:));
        fprintf('T1 CTRL name=%s rep=%d size=%s outclass=%s mean=%.17g std=%.17g min=%.17g max=%.17g warn_msg=[%s] warn_id=[%s]\n', ...
            cnames{k}, rep, mat2str(size(x)), class(J), mean(v), std(v), min(v), max(v), wm, wid);
    end
end
fprintf('T1 ctrl block done\n');

% Second-seed spot check: does a different seed change the values at all?
rng(20261212);
J2 = imnoise(int16(1000), 'poisson');
fprintf('T1 SEED2 name=s1000 seed=20261212 mean=%.17g min=%.17g max=%.17g\n', mean(double(J2(:))), min(double(J2(:))), max(double(J2(:))));
fprintf('T1 DONE\n');
