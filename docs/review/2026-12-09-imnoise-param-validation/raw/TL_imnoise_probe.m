% TL_imnoise_probe.m — 补测三格：C7 的实际值、C8 的复合性、uint8 路径的实际值域
A0 = reshape(uint8(0:15), 4, 4);
Ad = double(A0) / 255;

fprintf('P1 C7_values\n');
try
  J = imnoise('abc', 'gaussian');
  fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
  fprintf('  vals=%.17g %.17g %.17g\n', real(J(1)), real(J(2)), real(J(3)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('P2 C8_complex\n');
try
  J = imnoise(Ad, 'gaussian', 0, -0.01);
  fprintf('  NOERR class=%s isreal=%d maxabs=%.17g\n', class(J), isreal(J), max(abs(J(:))));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('P3 uint8_gaussian_range\n');
try
  J = imnoise(A0, 'gaussian');
  fprintf('  NOERR class=%s size=%s min=%d max=%d n1=%d\n', class(J), mat2str(size(J)), double(min(J(:))), double(max(J(:))), nnz(J(:) == 1));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('DONE\n');
