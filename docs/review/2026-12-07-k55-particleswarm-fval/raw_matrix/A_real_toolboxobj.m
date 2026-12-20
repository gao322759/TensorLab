addpath('F:/软件开发/TensorLab/toolbox/optim_batch');
try
  [x, fval] = particleswarm(@tl_testobj_scalar1, 1);
  disp('OK');
  disp(numel(x));
  disp(x);
  disp(fval);
catch err
  disp('ERRMSG:');
  disp(err.message);
end
disp('__P__');
