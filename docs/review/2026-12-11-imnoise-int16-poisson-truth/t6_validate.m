% t6_validate.m -- element-wise validation of the PRE-REGISTERED predictor vs actual imnoise.
% Pre-registration: MECHANISM-PREREGISTRATION-R1.md (sha D20601A8..579362, mtime 05:17:38).
% Predictor: predict_int16_poisson.m (sha 7A7DB581..9DD41B, mtime 05:17:11).
% Instruction to the process: rng(seed); J=imnoise(I,'poisson'); then Jp=predict_int16_poisson(I,seed).
% PASS criterion (written before running): every (cell,seed) mismatch==0.
fprintf('T6 begin\n');
fprintf('T6 version=%s computer=%s\n', version, computer);

seeds = [20261211 20261212 1 2];
% ---- cell table: name, I, fitmask(per seed), seeds ----
C = {};
C{end+1} = mk('s0',          int16(0),                            [1 0 0 0]);
C{end+1} = mk('s1to9_3x3',   int16(reshape(1:9,3,3)),             [1 1 1 1]);
C{end+1} = mk('s1000',       int16(1000),                         [1 1 1 1]);
C{end+1} = mk('s32767',      int16(32767),                        [1 0 0 0]);
C{end+1} = mk('sNeg32768',   int16(-32768),                       [1 0 0 0]);
C{end+1} = mk('sNeg1',       int16(-1),                           [1 0 0 0]);
C{end+1} = mk('s42',         int16(42),                           [0 0 0 0]);
C{end+1} = mk('s12345',      int16(12345),                        [0 0 0 0]);
C{end+1} = mk('sMix2x5',     int16(reshape([-5 0 7 100 -300 12345 -32768 32767 3 -2],2,5)), [0 0 0 0]);
C{end+1} = mk('big12345',    int16(12345*ones(64,64)),            [0 0 0 0]);
C{end+1} = mk('big1to9cycle',int16(reshape(mod(0:4095,9)+1,64,64)),[1 1 0 0]);  % seeds 20261211/20261212 FIT, 1/2 HOLD

total_mismatch = 0;
for k = 1:numel(C)
    c = C{k};
    for si = 1:numel(seeds)
        seed = seeds(si);
        rng(seed, 'twister');
        lastwarn('');
        J = imnoise(c.I, 'poisson');
        [wm, wid] = lastwarn;
        Jp = predict_int16_poisson(c.I, seed);   % re-seeds internally; does not read J
        N = numel(J);
        mm = sum(double(J(:)) ~= double(Jp(:)));
        total_mismatch = total_mismatch + mm;
        kact  = sum(double(J(:))  == 32767);
        kpred = sum(double(Jp(:)) == 32767);
        mact  = (65535*kact  - 32768*N) / N;
        mpred = (65535*kpred - 32768*N) / N;
        lab = 'HOLD'; if c.fit(si), lab = 'FIT'; end
        fprintf('T6 CELL name=%s seed=%d %s N=%d mismatch=%d k_act=%d k_pred=%d mean_act=%.17g mean_pred=%.17g warn_id=[%s]\n', ...
            c.name, seed, lab, N, mm, kact, kpred, mact, mpred, wid);
    end
end
fprintf('T6 TOTAL_MISMATCH=%d\n', total_mismatch);
if total_mismatch == 0
    fprintf('T6 RESULT=PASS\n');
else
    fprintf('T6 RESULT=FAIL\n');
end
fprintf('T6 DONE\n');

function s = mk(name, I, fit)
    % wrap non-scalar fields in cells so a 1x1 struct is always produced
    s = struct('name', {name}, 'I', {I}, 'fit', {fit});
end
