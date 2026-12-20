% t4_reproduce_old_number.m -- reproduce the (mean=-6976.3935..., std=32016.339...) line
% from .tmp\d3_dist\ml\s4_extra.m:13, which used int16(1000*ones(64,64)) with rng(20261210,'twister').
fprintf('T4 begin\n');
rng(20261210, 'twister');
J = imnoise(int16(1000 * ones(64, 64)), 'poisson');
d = double(J(:));
fprintf('T4 REPRO_64x64_1000 class=%s min=%d max=%d mean=%.17g std=%.17g lo=%d hi=%d other=%d\n', ...
    class(J), min(J(:)), max(J(:)), mean(d), std(d), sum(d == -32768), sum(d == 32767), sum(d ~= -32768 & d ~= 32767));

rng(20261210, 'twister');
J2 = imnoise(int16(1000), 'poisson');
fprintf('T4 SCALAR_1000 class=%s vals=%s\n', class(J2), mat2str(double(J2)));

rng(20261210, 'twister');
v = mod(0:4095, 9) + 1;
J3 = imnoise(int16(reshape(v, 64, 64)), 'poisson');
d3 = double(J3(:));
fprintf('T4 64x64_1to9 class=%s mean=%.17g std=%.17g lo=%d hi=%d other=%d\n', class(J3), mean(d3), std(d3), sum(d3 == -32768), sum(d3 == 32767), sum(d3 ~= -32768 & d3 ~= 32767));

rng(20261210, 'twister');
J4 = imnoise(int16(1000 * ones(8, 8)), 'poisson');
d4 = double(J4(:));
fprintf('T4 REPRO_8x8_1000 class=%s mean=%.17g std=%.17g lo=%d hi=%d other=%d\n', class(J4), mean(d4), std(d4), sum(d4 == -32768), sum(d4 == 32767), sum(d4 ~= -32768 & d4 ~= 32767));

rng(20261210, 'twister');
J5 = imnoise(uint16(32768 * ones(64, 64)), 'poisson');
d5 = double(J5(:));
fprintf('T4 REPRO_U16_64x64_32768 class=%s min=%d max=%d mean=%.17g std=%.17g\n', class(J5), min(J5(:)), max(J5(:)), mean(d5), std(d5));
fprintf('T4 DONE\n');
