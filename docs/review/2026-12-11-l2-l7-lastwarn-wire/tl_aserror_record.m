% tl_aserror_record.m -- does the anchor record a warning promoted to error?
% Same identifier as R2026a truth cell S4 (ml_lastwarn_states3.m:37-51, id MyPkg:e1).
% Read-only on the frozen anchor E223E4F4.
disp('BEGIN tl_aserror_record');
fprintf('TLVER|%s\n', version);

% A1: promoted-to-error, then read the record. R2026a S4 says: NOT recorded.
try
  lastwarn('');
  warning('error','MyPkg:e1');
  fprintf('OUT|A1|ERRMODE_OK\n');
  try
    warning('MyPkg:e1','promoted msg');
    fprintf('OUT|A1|NO_THROW\n');
  catch inner
    fprintf('OUT|A1|THROW|id=%s\n', inner.identifier);
  end
  s = warning('query','last');
  fprintf('OUT|A1|QUERY|id=[%s]|state=[%s]\n', s.identifier, s.state);
catch e
  fprintf('OUT|A1|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% A2: control -- same identifier, Display mode, then read. R2026a Display records.
try
  lastwarn('');
  warning('on','MyPkg:e1');
  warning('MyPkg:e1','displayed msg');
  s = warning('query','last');
  fprintf('OUT|A2|QUERY|id=[%s]|state=[%s]\n', s.identifier, s.state);
catch e
  fprintf('OUT|A2|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END tl_aserror_record');
