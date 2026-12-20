% probe_kaiserord_crosscheck.m
% 目的：Leader 05:15 要求的「改 demo 必须双向对拍」的 TL 侧取值。
% 输入 = 拟采用的 2 边过渡带写法；输出用 %.17g 全精度，便于与 MATLAB 逐位比对。
[n, Wn, beta, ftype] = kaiserord([0.2 0.3], [1 0], [0.01 0.001], 2);
fprintf('CROSS_n=%d\n', n);
fprintf('CROSS_Wn=%.17g\n', Wn);
fprintf('CROSS_beta=%.17g\n', beta);
fprintf('CROSS_ftype=%s\n', ftype);
disp('CROSS_DONE');
