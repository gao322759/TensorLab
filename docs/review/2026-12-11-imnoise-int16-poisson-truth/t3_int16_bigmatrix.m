% t3_int16_bigmatrix.m -- does "only two rails" survive at N=4096?
% Not part of the fitting set. Counts, element by element: rail-low / rail-high / anything else.
fprintf('T3 begin\n');
fprintf('T3 purpose=N=4096 (64x64) rail census; NOT in fitting set\n');
seeds = [20261211 20261212 1 2];
a = int16(12345 * ones(64, 64));
v = mod(0:4095, 9) + 1;
b = int16(reshape(v, 64, 64));
names = {'big12345','big1to9cycle'};
xs = {a, b};
for k = 1:2
    x = xs{k};
    for si = 1:numel(seeds)
        rng(seeds(si));
        lastwarn('');
        J = imnoise(x, 'poisson');
        [wm, wid] = lastwarn;
        d = double(J);
        n = numel(d);
        lo = sum(d(:) == -32768);
        hi = sum(d(:) == 32767);
        other = n - lo - hi;
        u = numel(unique(d));
        fprintf('T3 CELL name=%s seed=%d N=%d lo32768=%d hi32767=%d OTHER=%d nUnique=%d hi_frac=%.17g min=%.17g max=%.17g warn_id=[%s]\n', ...
            names{k}, seeds(si), n, lo, hi, other, u, hi / n, min(d(:)), max(d(:)), wid);
        if other > 0
            o = d(:);
            o = o(o ~= -32768 & o ~= 32767);
            fprintf('T3 OTHER_VALUES name=%s seed=%d count=%d first=%s\n', names{k}, seeds(si), numel(o), mat2str(o(1:min(10, numel(o)))'));
        end
    end
end
fprintf('T3 DONE\n');
