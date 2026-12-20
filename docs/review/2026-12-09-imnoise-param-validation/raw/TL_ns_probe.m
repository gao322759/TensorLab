% TL_ns_probe.m — 核 m 侧 error 的 identifier 顶层命名空间是否被重写（只读探测）
try
  error('MATLAB:a:b', 'x');
catch e
  fprintf('P1 MATLAB_prefix id=%s\n', e.identifier);
end

try
  error('images:c:d', 'x');
catch e
  fprintf('P2 images_prefix id=%s\n', e.identifier);
end

try
  error('Control:design:lqr2', 'x');
catch e
  fprintf('P3 Control_prefix id=%s\n', e.identifier);
end

try
  error('nosuchns:e:f', 'x');
catch e
  fprintf('P4 nobodyns_prefix id=%s\n', e.identifier);
end

try
  error('bareid', 'x');
catch e
  fprintf('P5 no_colon id=%s\n', e.identifier);
end

fprintf('P6 uint8_plus_doublerow\n');
try
  v = uint8([1 2]) + [0.5 0.5];
  fprintf('  NOERR class=%s vals=%.17g %.17g\n', class(v), double(v(1)), double(v(2)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('P7 uint8_plus_scalar\n');
try
  v = uint8([1 2]) + 0.5;
  fprintf('  NOERR class=%s vals=%.17g %.17g\n', class(v), double(v(1)), double(v(2)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('DONE\n');
