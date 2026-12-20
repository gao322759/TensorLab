% tl_nargin.m -- TensorLab (anchor E223E4F4) behaviour grid for nargin('<name>')
% Mirrors ml_nargin.m case-for-case, same OUT format. ASCII only.
disp('BEGIN tl_nargin');
fprintf('TLVER|%s\n', version);

% N01 two declared parameters
try
  v = nargin('aux2args');
  fprintf('OUT|N01|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N01|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N02 zero declared parameters
try
  v = nargin('aux0args');
  fprintf('OUT|N02|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N02|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N03 varargin only
try
  v = nargin('auxvarargin');
  fprintf('OUT|N03|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N03|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N04 one fixed parameter plus varargin
try
  v = nargin('aux_mixed');
  fprintf('OUT|N04|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N04|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N05 function that itself reads the nargin variable
try
  v = nargin('aux_narginreport');
  fprintf('OUT|N05|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N05|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N06 builtin sin
try
  v = nargin('sin');
  fprintf('OUT|N06|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N06|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N07 builtin max
try
  v = nargin('max');
  fprintf('OUT|N07|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N07|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N08 builtin plot
try
  v = nargin('plot');
  fprintf('OUT|N08|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N08|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N09 builtin ishermitian
try
  v = nargin('ishermitian');
  fprintf('OUT|N09|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N09|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N10 script file (not a function)
try
  v = nargin('aux_script');
  fprintf('OUT|N10|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N10|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N11 unknown function name
try
  v = nargin('no_such_fun_xyz');
  fprintf('OUT|N11|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N11|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N12 abnormal: extra second argument
try
  v = nargin('aux2args','extra');
  fprintf('OUT|N12|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N12|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N13 abnormal: numeric argument
try
  v = nargin(5);
  fprintf('OUT|N13|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N13|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N14 control: in-function nargin variable (two calls, different arity)
try
  [v1,w1] = aux_narginreport(7);
  [v2,w2] = aux_narginreport(7,9);
  fprintf('OUT|N14|v1=%d|w1=%d|v2=%d|w2=%d\n', v1, w1, v2, w2);
catch e
  fprintf('OUT|N14|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N15 control: bare nargin at script level (no argument)
try
  z = nargin;
  fprintf('OUT|N15|class=%s|val=%d\n', class(z), z);
catch e
  fprintf('OUT|N15|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% N16 abnormal: empty name
try
  v = nargin('');
  fprintf('OUT|N16|class=%s|val=%d\n', class(v), v);
catch e
  fprintf('OUT|N16|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END tl_nargin');
