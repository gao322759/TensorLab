addpath('F:/软件开发/TensorLab/toolbox/optim_batch');
addpath('F:/软件开发/TensorLab/target/k55/matrix');
[x, fval] = particleswarm(@k55obj, 1);
disp('OK');
disp(numel(x));
disp('__P__');
