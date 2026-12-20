% Out-of-scope probe: same-family `{:?}` sites that are NOT among the 11 audited cases.
% Purpose: record whether the 2026-12-07 message fix covered the whole family or only the 11 cases.
% Read-only observation; nothing here is part of TL-L5-DEBUG-STRING-LEAK's 11-case range.
fprintf('FAM dot\n');
try
  clear;
  y = dot('a','b');
  fprintf('FAM dot NOERR\n');
catch err
  fprintf('FAM dot MSG <%s>\n', err.message);
end
fprintf('FAM cross\n');
try
  clear;
  y = cross('a','b');
  fprintf('FAM cross NOERR\n');
catch err
  fprintf('FAM cross MSG <%s>\n', err.message);
end
fprintf('FAM det\n');
try
  clear;
  y = det('abc');
  fprintf('FAM det NOERR\n');
catch err
  fprintf('FAM det MSG <%s>\n', err.message);
end
fprintf('FAM bandwidth\n');
try
  clear;
  y = bandwidth('a');
  fprintf('FAM bandwidth NOERR\n');
catch err
  fprintf('FAM bandwidth MSG <%s>\n', err.message);
end
fprintf('FAM ishermitian\n');
try
  clear;
  y = ishermitian('a');
  fprintf('FAM ishermitian NOERR\n');
catch err
  fprintf('FAM ishermitian MSG <%s>\n', err.message);
end
fprintf('FAM issymmetric\n');
try
  clear;
  y = issymmetric('a');
  fprintf('FAM issymmetric NOERR\n');
catch err
  fprintf('FAM issymmetric MSG <%s>\n', err.message);
end
fprintf('FAM symrcm\n');
try
  clear;
  y = symrcm('a');
  fprintf('FAM symrcm NOERR\n');
catch err
  fprintf('FAM symrcm MSG <%s>\n', err.message);
end
