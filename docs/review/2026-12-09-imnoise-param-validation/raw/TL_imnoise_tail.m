% TL_imnoise_tail.m — G1..G6 的 TL 侧对应格（冻结 exe，修复前）
A0 = reshape(uint8(0:15), 4, 4);
Ad = double(A0) / 255;

fprintf('G1 uint8_plus_doublerow\n');
try
  v = uint8([1 2]) + [0.5 0.5];
  fprintf('  NOERR class=%s\n', class(v));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('G2 imnoise_uint8_gaussian\n');
try
  J = imnoise(A0, 'gaussian');
  fprintf('  NOERR class=%s size=%s min=%.17g max=%.17g\n', class(J), mat2str(size(J)), double(min(J(:))), double(max(J(:))));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('G3 saltpepper_D_over1\n');
try
  J = imnoise(Ad, 'salt & pepper', 1.5);
  fprintf('  NOERR class=%s size=%s min=%.17g max=%.17g changed=%d\n', class(J), mat2str(size(J)), double(min(J(:))), double(max(J(:))), nnz(J(:) ~= Ad(:)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('G4 gaussian_nonnum_a\n');
try
  J = imnoise(Ad, 'gaussian', 'a');
  fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('G5 error_bare_identifier\n');
try
  error('bareid', 'boom');
  fprintf('  NOERR unexpected\n');
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('G6 uint8_plus_scalar\n');
try
  v = uint8([1 2]) + 0.5;
  fprintf('  NOERR class=%s vals=%.17g %.17g\n', class(v), double(v(1)), double(v(2)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('DONE\n');
