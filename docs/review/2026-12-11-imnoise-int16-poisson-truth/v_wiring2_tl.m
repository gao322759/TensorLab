% v_wiring2_tl.m -- reusable TL-side verification of "位级跟" (zero-edit rerun after rand同流).
% Reuses the SAME 44 (cell,seed) as t6 and the SAME engine-independent oracle predict_int16_poisson.m.
% Run (after TL rand==R2026a and imnoise int16 poisson branch implemented):
%   target\debug\tensorlab.exe run docs\review\2026-12-11-imnoise-int16-poisson-truth\v_wiring2_tl.m --timeout-ms 180000
% Before that, expected result: imnoise('poisson') errors (no branch) -> ERR lines + RESULT=FAIL (this is NOT a regression).
% NOTE: predict_int16_poisson.m is in this same directory but NOT on TL's default path -> addpath here.
addpath('F:\软件开发\TensorLab\docs\review\2026-12-11-imnoise-int16-poisson-truth');
fprintf('V begin\n');
seeds = [20261211 20261212 1 2];
names = {'s0','s1to9_3x3','s1000','s32767','sNeg32768','sNeg1','s42','s12345','sMix2x5','big12345','big1to9cycle'};
Is = { int16(0), int16(reshape(1:9,3,3)), int16(1000), int16(32767), int16(-32768), int16(-1), ...
       int16(42), int16(12345), int16(reshape([-5 0 7 100 -300 12345 -32768 32767 3 -2],2,5)), ...
       int16(12345*ones(64,64)), int16(reshape(mod(0:4095,9)+1,64,64)) };
total = 0;
errcnt = 0;
for k = 1:numel(names)
    for si = 1:numel(seeds)
        seed = seeds(si);
        try
            rng(seed,'twister');
            J  = imnoise(Is{k}, 'poisson');
            Jp = predict_int16_poisson(Is{k}, seed);
            N  = numel(double(J));
            mm = sum(double(J(:)) ~= double(Jp(:)));
            total = total + mm;
            fprintf('V %s seed=%d N=%d mismatch=%d\n', names{k}, seed, N, mm);
        catch e
            errcnt = errcnt + 1;
            fprintf('V %s seed=%d ERR id=%s\n', names{k}, seed, e.identifier);
        end
    end
end
if errcnt == 0 && total == 0
    fprintf('V RESULT=PASS total_mismatch=%d err=0\n', total);
else
    fprintf('V RESULT=FAIL total_mismatch=%d err=%d\n', total, errcnt);
end
fprintf('V DONE\n');
