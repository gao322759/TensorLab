% ML_spfun_u1u3.m — spfun 校验顺序 2x2 四格 + U2 + U3（MATLAB R2026a 真值）
% 只用 ASCII 标签；中文文案由 MATLAB 自己输出（locale 依赖，见 PLAN Q1）
fprintf('U1a fcn_bad_S_bad  spfun(1,abc)\n');
try
  T = spfun(1, 'abc');
  fprintf('  NOERR class=%s val=%s\n', class(T), mat2str(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U1b fcn_bad_S_good spfun(1,sparse([4 0;0 9]))\n');
try
  T = spfun(1, sparse([4 0;0 9]));
  fprintf('  NOERR class=%s full=%s\n', class(T), mat2str(full(T)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U1c fcn_good_S_bad spfun(@sqrt,abc)\n');
try
  T = spfun(@sqrt, 'abc');
  fprintf('  NOERR class=%s val=%s\n', class(T), mat2str(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U1d both_good     spfun(@sqrt,sparse([4 0;0 9]))\n');
try
  T = spfun(@sqrt, sparse([4 0;0 9]));
  fprintf('  NOERR class=%s full=%s nnz=%d\n', class(T), mat2str(full(T)), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U2 char_fcn       spfun(sqrt,sparse([4 0;0 9]))\n');
try
  T = spfun('sqrt', sparse([4 0;0 9]));
  fprintf('  NOERR class=%s full=%s nnz=%d\n', class(T), mat2str(full(T)), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U3 one_arg        spfun(sqrt)\n');
try
  T = spfun('sqrt');
  fprintf('  NOERR class=%s val=%s\n', class(T), mat2str(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('DONE\n');
