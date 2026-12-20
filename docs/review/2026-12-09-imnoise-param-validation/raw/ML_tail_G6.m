fprintf('G6 uint8_plus_scalar\n');
try
  v = uint8([1 2]) + 0.5;
  fprintf('  NOERR class=%s vals=%.17g %.17g\n', class(v), double(v(1)), double(v(2)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end
fprintf('DONE\n');
