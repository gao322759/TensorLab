addpath('F:/软件开发/TensorLab/toolbox/optim_batch');
addpath('F:/软件开发/TensorLab/target/k55/matrix');
try
  [x, fval] = particleswarm(@k55obj, 1);
  disp('OK');
  disp(numel(x));
  disp(x);
  disp(fval);
catch err
  disp('ERRMSG:');
  disp(err.message);
end
disp('__P__');
