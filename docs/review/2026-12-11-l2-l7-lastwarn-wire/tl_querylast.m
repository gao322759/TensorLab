% tl_querylast.m -- observe the kernel's last_warning record through warning('query','last')
% Uses warning('query','last') because it is the only surface on the anchor that reads
% WarningManager.last_warning without needing lastwarn.
disp('BEGIN tl_querylast');

% D: fresh process, nothing has been warned yet
try
  s = warning('query','last');
  fprintf('OUT|D|id=[%s]|state=[%s]\n', s.identifier, s.state);
catch e
  fprintf('OUT|D|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% A: identifier switched off, then a warning on that identifier
try
  warning('off','s:1');
  warning('s:1','suppressed msg');
  s = warning('query','last');
  fprintf('OUT|A|id=[%s]|state=[%s]\n', s.identifier, s.state);
catch e
  fprintf('OUT|A|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% C: global off, then a warning, then restore
try
  warning('off','all');
  warning('g:1','global off msg');
  warning('on','all');
  s = warning('query','last');
  fprintf('OUT|C|id=[%s]|state=[%s]\n', s.identifier, s.state);
catch e
  fprintf('OUT|C|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% B: displayed warning (control for A/C)
try
  warning('on','s:1');
  warning('d:1','displayed msg');
  s = warning('query','last');
  fprintf('OUT|B|id=[%s]|state=[%s]\n', s.identifier, s.state);
catch e
  fprintf('OUT|B|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END tl_querylast');
