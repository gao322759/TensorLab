% probe_kaiserord_crosscheck_ml.m
% MATLAB 侧同一输入的取值（%.17g 全精度），用于与 TL 逐位对拍。
[n, Wn, beta, ftype] = kaiserord([0.2 0.3], [1 0], [0.01 0.001], 2);
fprintf('CROSS_n=%d\n', n);
fprintf('CROSS_Wn=%.17g\n', Wn);
fprintf('CROSS_beta=%.17g\n', beta);
fprintf('CROSS_ftype=%s\n', ftype);
disp('CROSS_DONE');
