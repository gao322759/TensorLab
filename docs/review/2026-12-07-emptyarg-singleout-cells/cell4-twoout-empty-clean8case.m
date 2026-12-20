% 由 tests/toolbox_compare.mjs 生成，请勿手改

try; more off; catch; end

fprintf('CASE simulannealbnd-normal-1\n');
try
  clear;
  fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[],[],[]);
  fprintf('BEGIN simulannealbnd-normal-1 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-normal-1 x\n');
  fprintf('BEGIN simulannealbnd-normal-1 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-normal-1 fval\n');
catch err
  fprintf('ERR simulannealbnd-normal-1 %s\n', err.message);
end

fprintf('CASE simulannealbnd-normal-2\n');
try
  clear;
  fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[-2;-2],[2;2],[]);
  fprintf('BEGIN simulannealbnd-normal-2 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-normal-2 x\n');
  fprintf('BEGIN simulannealbnd-normal-2 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-normal-2 fval\n');
catch err
  fprintf('ERR simulannealbnd-normal-2 %s\n', err.message);
end

fprintf('CASE simulannealbnd-normal-3\n');
try
  clear;
  fun=@tl_testobj_quad3; [x,fval]=simulannealbnd(fun,[0;0;0],[],[],[]);
  fprintf('BEGIN simulannealbnd-normal-3 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-normal-3 x\n');
  fprintf('BEGIN simulannealbnd-normal-3 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-normal-3 fval\n');
catch err
  fprintf('ERR simulannealbnd-normal-3 %s\n', err.message);
end

fprintf('CASE simulannealbnd-boundary-4\n');
try
  clear;
  fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);
  fprintf('BEGIN simulannealbnd-boundary-4 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-boundary-4 x\n');
  fprintf('BEGIN simulannealbnd-boundary-4 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-boundary-4 fval\n');
catch err
  fprintf('ERR simulannealbnd-boundary-4 %s\n', err.message);
end

fprintf('CASE simulannealbnd-boundary-5\n');
try
  clear;
  fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[0;0],[1;1],[]);
  fprintf('BEGIN simulannealbnd-boundary-5 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-boundary-5 x\n');
  fprintf('BEGIN simulannealbnd-boundary-5 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-boundary-5 fval\n');
catch err
  fprintf('ERR simulannealbnd-boundary-5 %s\n', err.message);
end

fprintf('CASE simulannealbnd-boundary-6\n');
try
  clear;
  fun=@tl_testobj_quad2; [x,fval]=simulannealbnd(fun,[0;0],[1;1],[1;1],[]);
  fprintf('BEGIN simulannealbnd-boundary-6 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-boundary-6 x\n');
  fprintf('BEGIN simulannealbnd-boundary-6 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-boundary-6 fval\n');
catch err
  fprintf('ERR simulannealbnd-boundary-6 %s\n', err.message);
end

fprintf('CASE simulannealbnd-abnormal-7\n');
try
  clear;
  rng(1); fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[]);
  fprintf('BEGIN simulannealbnd-abnormal-7 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-abnormal-7 x\n');
  fprintf('BEGIN simulannealbnd-abnormal-7 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-abnormal-7 fval\n');
catch err
  fprintf('ERR simulannealbnd-abnormal-7 %s\n', err.message);
end

fprintf('CASE simulannealbnd-abnormal-8\n');
try
  clear;
  fun=@(x) sum(x.^2); [x,fval]=simulannealbnd(fun,[0;0],[2;2],[0;0]);
  fprintf('BEGIN simulannealbnd-abnormal-8 x\n');
  tl_d = size(x);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(x);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(x), imag(x));
  else
    tl_v = x(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-abnormal-8 x\n');
  fprintf('BEGIN simulannealbnd-abnormal-8 fval\n');
  tl_d = size(fval);
  fprintf('D %d\n', numel(tl_d));
  for tl_j=1:numel(tl_d); fprintf('D %d\n', tl_d(tl_j)); end
  tl_n = numel(fval);
  if tl_n == 1
    fprintf('V %.17g %.17g\n', real(fval), imag(fval));
  else
    tl_v = fval(:);
    for tl_i=1:numel(tl_v); fprintf('V %.17g %.17g\n', real(tl_v(tl_i)), imag(tl_v(tl_i))); end
  end
  fprintf('END simulannealbnd-abnormal-8 fval\n');
catch err
  fprintf('ERR simulannealbnd-abnormal-8 %s\n', err.message);
end
