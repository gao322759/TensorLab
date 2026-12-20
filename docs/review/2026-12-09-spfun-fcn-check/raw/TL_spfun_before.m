% TL_spfun_before.m — 修复前基线：与 .tmp\ml_spfun_truth.m 同 5 例 + 能力探测
fprintf('CASE1 spfun(1,sparse(2,2))\n');
try
  T = spfun(1, sparse(2,2));
  fprintf('  NOERR class=%s size=%s nnz=%d\n', class(T), mat2str(size(T)), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('CASE2 spfun(1,sparse(2,2)+1)\n');
try
  T = spfun(1, sparse(2,2)+1);
  fprintf('  NOERR class=%s nnz=%d\n', class(T), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('CASE3 spfun(@sqrt,sparse(2,2))\n');
try
  T = spfun(@sqrt, sparse(2,2));
  fprintf('  NOERR class=%s nnz=%d\n', class(T), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('CASE4 spfun(1,sparse([1 0;0 2]))\n');
try
  T = spfun(1, sparse([1 0;0 2]));
  fprintf('  NOERR class=%s nnz=%d\n', class(T), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('CASE5 spfun(42,sparse([3 0;0 4]))\n');
try
  T = spfun(42, sparse([3 0;0 4]));
  fprintf('  NOERR class=%s nnz=%d\n', class(T), nnz(T));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE class(@sqrt)\n');
try
  fprintf('  class=%s\n', class(@sqrt));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE class(1)\n');
try
  fprintf('  class=%s\n', class(1));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE isa(@sqrt,function_handle)\n');
try
  fprintf('  isa=%d\n', isa(@sqrt, 'function_handle'));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE ischar(abc) / ischar(1)\n');
try
  fprintf('  ischar_abc=%d\n', ischar('abc'));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end
try
  fprintf('  ischar_1=%d\n', ischar(1));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('PROBE error with MATLAB: style id\n');
try
  error('MATLAB:feval:argMustBeStringOrHandle', 'probe message');
catch e
  fprintf('  id=%s\n', e.identifier);
end

fprintf('DONE\n');
