addpath('F:/软件开发/TensorLab/toolbox/optim_batch');
try
  f = @(x) (x-1)^2;
  [x, fval] = particleswarm(f, 1);
  disp('OK');
  disp(numel(x));
  disp(x);
  disp(fval);
catch err
  disp('ERRMSG:');
  disp(err.message);
end
disp('__P__');
