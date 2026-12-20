% MATLAB-side substitute for pzplot-abnormal-6 (pzplot itself creates a figure and is
% excluded from the MATLAB batch by tests/toolbox_compare.mjs GRAPHICS_RE; this machine's
% virtual GPU crashes MATLAB on figure creation). Only the pzmap call is exercised.
fprintf('CASE pzplot-abnormal-6-pzmaponly\n');
try
  clear;
  [p,z] = pzmap(1);
  fprintf('NOERR pzplot-abnormal-6-pzmaponly\n');
catch err
  fprintf('ERR pzplot-abnormal-6-pzmaponly ID <%s>\n', err.identifier);
  fprintf('ERR pzplot-abnormal-6-pzmaponly MSG <%s>\n', err.message);
end
