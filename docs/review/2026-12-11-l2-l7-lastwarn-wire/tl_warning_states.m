% tl_warning_states.m -- TensorLab (anchor E223E4F4) warning state machine coverage
% Which warning modes does the current runtime accept, and what does each do?
disp('BEGIN tl_warning_states');
fprintf('TLVER|%s\n', version);

% T1 global off / on accepted?
try
  warning('off','all');
  fprintf('OUT|T1|OFF_ALL_OK\n');
  warning('on','all');
  fprintf('OUT|T1|ON_ALL_OK\n');
catch e
  fprintf('OUT|T1|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% T2 once mode accepted?
try
  warning('once','o:1');
  fprintf('OUT|T2|ONCE_OK\n');
  warning('o:1','once first');
  warning('o:1','once second');
  fprintf('OUT|T2|ISSUED\n');
  warning('on','o:1');
catch e
  fprintf('OUT|T2|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% T3 warning promoted to error: identifier and throwability
try
  warning('error','e:1');
  fprintf('OUT|T3|ERRMODE_OK\n');
  try
    warning('e:1','promoted msg');
    fprintf('OUT|T3|NO_THROW\n');
  catch inner
    fprintf('OUT|T3|THROW|id=%s|msg=[%s]\n', inner.identifier, inner.message);
  end
  warning('on','e:1');
catch e
  fprintf('OUT|T3|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% T4 is there any query surface that exposes the last warning?
try
  s = warning('query','last');
  fprintf('OUT|T4|QUERY_LAST_OK|class=%s|id=[%s]|state=[%s]\n', class(s), s.identifier, s.state);
catch e
  fprintf('OUT|T4|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END tl_warning_states');
