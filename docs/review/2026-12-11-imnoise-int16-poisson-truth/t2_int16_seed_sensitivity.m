% t2_int16_seed_sensitivity.m -- is the int16 poisson output a function of the RNG state?
% Same input, four different seeds; print every element so the values are checkable.
fprintf('T2 begin\n');
seeds = [20261211 20261212 1 2];
xs = { int16(reshape(1:9,3,3)), int16(42), int16(1000), int16(12345), int16(reshape([-5 0 7 100 -300 12345 -32768 32767 3 -2],2,5)) };
names = {'s1to9_3x3','s42','s1000','s12345','sMix2x5'};
for k = 1:numel(xs)
    x = xs{k};
    for si = 1:numel(seeds)
        rng(seeds(si));
        lastwarn('');
        J = imnoise(x, 'poisson');
        [wm, wid] = lastwarn;
        fprintf('T2 CELL name=%s seed=%d outclass=%s vals=%s mean=%.17g warn_id=[%s]\n', ...
            names{k}, seeds(si), class(J), mat2str(double(J)), mean(double(J(:))), wid);
    end
end
fprintf('T2 DONE\n');
