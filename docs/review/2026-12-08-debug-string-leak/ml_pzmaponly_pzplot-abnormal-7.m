% MATLAB-side substitute for pzplot-abnormal-7 (see ml_pzmaponly_pzplot-abnormal-6.m).
fprintf('CASE pzplot-abnormal-7-pzmaponly\n');
try
  clear;
  [p,z] = pzmap([]);
  fprintf('NOERR pzplot-abnormal-7-pzmaponly\n');
catch err
  fprintf('ERR pzplot-abnormal-7-pzmaponly ID <%s>\n', err.identifier);
  fprintf('ERR pzplot-abnormal-7-pzmaponly MSG <%s>\n', err.message);
end
