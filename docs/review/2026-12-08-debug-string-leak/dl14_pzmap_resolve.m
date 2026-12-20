% Resolve which pzmap MATLAB actually calls, to explain why pzmap(1) answers
% "Wrong number of input arguments." instead of a model-type error.
fprintf('CASE pzmap_resolve\n');
try
  clear;
  fprintf('WHICH <%s>\n', which('pzmap'));
  fprintf('EXIST <%d>\n', exist('pzmap'));
  try
    fprintf('NARGIN <%d>\n', nargin('pzmap'));
  catch err
    fprintf('NARGIN_ERR <%s>\n', err.message);
  end
  try
    fprintf('NARGOUT <%d>\n', nargout('pzmap'));
  catch err
    fprintf('NARGOUT_ERR <%s>\n', err.message);
  end
  fprintf('VER <%s>\n', version);
catch err
  fprintf('ERR pzmap_resolve MSG <%s>\n', err.message);
end
