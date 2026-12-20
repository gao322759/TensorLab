% TL_spfun_probe2.m — char fcn 支撑能力探测（只读）+ U1-U3 在 TL 上的现状
fprintf('PROBE class(sqrt)\n');
try
  fprintf('  class=%s\n', class('sqrt'));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE isa_char_sqrt\n');
try
  fprintf('  isa=%d\n', isa('sqrt', 'function_handle'));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE ischar_sqrt\n');
try
  fprintf('  ischar=%d\n', ischar('sqrt'));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE str2func\n');
try
  h = str2func('sqrt');
  fprintf('  class=%s v=%s\n', class(h), mat2str(h(4)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE feval(char)\n');
try
  fprintf('  v=%s\n', mat2str(feval('sqrt', 4)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE feval(handle)\n');
try
  fprintf('  v=%s\n', mat2str(feval(@sqrt, 4)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U1a spfun(1,abc)\n');
try
  T = spfun(1, 'abc');
  fprintf('  NOERR class=%s val=%s\n', class(T), mat2str(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U1b spfun(1,sparse([4 0;0 9]))\n');
try
  T = spfun(1, sparse([4 0;0 9]));
  fprintf('  NOERR full=%s\n', mat2str(full(T)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U1c spfun(@sqrt,abc)\n');
try
  T = spfun(@sqrt, 'abc');
  fprintf('  NOERR class=%s val=%s\n', class(T), mat2str(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U1d spfun(@sqrt,sparse([4 0;0 9]))\n');
try
  T = spfun(@sqrt, sparse([4 0;0 9]));
  fprintf('  NOERR full=%s nnz=%d\n', mat2str(full(T)), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U2 spfun(sqrt,sparse([4 0;0 9]))\n');
try
  T = spfun('sqrt', sparse([4 0;0 9]));
  fprintf('  NOERR full=%s nnz=%d\n', mat2str(full(T)), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('U3 spfun(sqrt) one arg\n');
try
  T = spfun('sqrt');
  fprintf('  NOERR class=%s val=%s\n', class(T), mat2str(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('DONE\n');
