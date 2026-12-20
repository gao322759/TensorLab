% TL sparse acceptance probe (generated): 5 functions x 12 input classes
try
  v = ishermitian(eye(2));
  fprintf('ishermitian|double_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|double_eye2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(single(eye(2)));
  fprintf('ishermitian|single_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|single_eye2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(logical(eye(2)));
  fprintf('ishermitian|logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(sparse(eye(2)));
  fprintf('ishermitian|sparse_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|sparse_eye2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(sparse(eye(3)));
  fprintf('ishermitian|sparse_eye3|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|sparse_eye3|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(sparse(2,2));
  fprintf('ishermitian|sparse_zeros2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|sparse_zeros2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(sparse(logical(eye(2))));
  fprintf('ishermitian|sparse_logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|sparse_logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(int8(eye(2)));
  fprintf('ishermitian|int8_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|int8_eye2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian('ab');
  fprintf('ishermitian|char_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|char_ab|ERR|%s\n', e.identifier);
end
try
  v = ishermitian("ab");
  fprintf('ishermitian|string_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|string_ab|ERR|%s\n', e.identifier);
end
try
  v = ishermitian({1,2});
  fprintf('ishermitian|cell_1x2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|cell_1x2|ERR|%s\n', e.identifier);
end
try
  v = ishermitian(complex(eye(2)));
  fprintf('ishermitian|complex_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('ishermitian|complex_eye2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(eye(2));
  fprintf('issymmetric|double_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|double_eye2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(single(eye(2)));
  fprintf('issymmetric|single_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|single_eye2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(logical(eye(2)));
  fprintf('issymmetric|logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(sparse(eye(2)));
  fprintf('issymmetric|sparse_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|sparse_eye2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(sparse(eye(3)));
  fprintf('issymmetric|sparse_eye3|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|sparse_eye3|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(sparse(2,2));
  fprintf('issymmetric|sparse_zeros2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|sparse_zeros2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(sparse(logical(eye(2))));
  fprintf('issymmetric|sparse_logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|sparse_logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(int8(eye(2)));
  fprintf('issymmetric|int8_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|int8_eye2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric('ab');
  fprintf('issymmetric|char_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|char_ab|ERR|%s\n', e.identifier);
end
try
  v = issymmetric("ab");
  fprintf('issymmetric|string_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|string_ab|ERR|%s\n', e.identifier);
end
try
  v = issymmetric({1,2});
  fprintf('issymmetric|cell_1x2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|cell_1x2|ERR|%s\n', e.identifier);
end
try
  v = issymmetric(complex(eye(2)));
  fprintf('issymmetric|complex_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('issymmetric|complex_eye2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(eye(2));
  fprintf('bandwidth|double_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|double_eye2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(single(eye(2)));
  fprintf('bandwidth|single_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|single_eye2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(logical(eye(2)));
  fprintf('bandwidth|logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(sparse(eye(2)));
  fprintf('bandwidth|sparse_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|sparse_eye2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(sparse(eye(3)));
  fprintf('bandwidth|sparse_eye3|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|sparse_eye3|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(sparse(2,2));
  fprintf('bandwidth|sparse_zeros2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|sparse_zeros2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(sparse(logical(eye(2))));
  fprintf('bandwidth|sparse_logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|sparse_logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(int8(eye(2)));
  fprintf('bandwidth|int8_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|int8_eye2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth('ab');
  fprintf('bandwidth|char_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|char_ab|ERR|%s\n', e.identifier);
end
try
  v = bandwidth("ab");
  fprintf('bandwidth|string_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|string_ab|ERR|%s\n', e.identifier);
end
try
  v = bandwidth({1,2});
  fprintf('bandwidth|cell_1x2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|cell_1x2|ERR|%s\n', e.identifier);
end
try
  v = bandwidth(complex(eye(2)));
  fprintf('bandwidth|complex_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('bandwidth|complex_eye2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(eye(2));
  fprintf('symrcm|double_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|double_eye2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(single(eye(2)));
  fprintf('symrcm|single_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|single_eye2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(logical(eye(2)));
  fprintf('symrcm|logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(sparse(eye(2)));
  fprintf('symrcm|sparse_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|sparse_eye2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(sparse(eye(3)));
  fprintf('symrcm|sparse_eye3|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|sparse_eye3|ERR|%s\n', e.identifier);
end
try
  v = symrcm(sparse(2,2));
  fprintf('symrcm|sparse_zeros2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|sparse_zeros2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(sparse(logical(eye(2))));
  fprintf('symrcm|sparse_logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|sparse_logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(int8(eye(2)));
  fprintf('symrcm|int8_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|int8_eye2|ERR|%s\n', e.identifier);
end
try
  v = symrcm('ab');
  fprintf('symrcm|char_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|char_ab|ERR|%s\n', e.identifier);
end
try
  v = symrcm("ab");
  fprintf('symrcm|string_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|string_ab|ERR|%s\n', e.identifier);
end
try
  v = symrcm({1,2});
  fprintf('symrcm|cell_1x2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|cell_1x2|ERR|%s\n', e.identifier);
end
try
  v = symrcm(complex(eye(2)));
  fprintf('symrcm|complex_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('symrcm|complex_eye2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(eye(2));
  fprintf('isdiag|double_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|double_eye2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(single(eye(2)));
  fprintf('isdiag|single_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|single_eye2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(logical(eye(2)));
  fprintf('isdiag|logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(sparse(eye(2)));
  fprintf('isdiag|sparse_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|sparse_eye2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(sparse(eye(3)));
  fprintf('isdiag|sparse_eye3|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|sparse_eye3|ERR|%s\n', e.identifier);
end
try
  v = isdiag(sparse(2,2));
  fprintf('isdiag|sparse_zeros2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|sparse_zeros2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(sparse(logical(eye(2))));
  fprintf('isdiag|sparse_logical_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|sparse_logical_eye2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(int8(eye(2)));
  fprintf('isdiag|int8_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|int8_eye2|ERR|%s\n', e.identifier);
end
try
  v = isdiag('ab');
  fprintf('isdiag|char_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|char_ab|ERR|%s\n', e.identifier);
end
try
  v = isdiag("ab");
  fprintf('isdiag|string_ab|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|string_ab|ERR|%s\n', e.identifier);
end
try
  v = isdiag({1,2});
  fprintf('isdiag|cell_1x2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|cell_1x2|ERR|%s\n', e.identifier);
end
try
  v = isdiag(complex(eye(2)));
  fprintf('isdiag|complex_eye2|OK|class=%s|sparse=%d|val=%s\n', class(v), issparse(v), strtrim(sprintf('%.17g ', v)));
catch e
  fprintf('isdiag|complex_eye2|ERR|%s\n', e.identifier);
end
fprintf('MATLAB_VERSION=%s\n', version);
