% tl_lastwarn_semantics.m -- post-change behaviour probes for the `lastwarn` builtin (O1 route).
% Each cell maps to an R2026a truth cell already recorded in this unit or in
% docs/review/2026-12-11-l2-base-api-lastwarn-nargin/.
disp('BEGIN tl_lastwarn_semantics');
fprintf('TLVER|%s\n', version);

% P1: suppressed state must be recorded AND lastwarn must return it (proves the builtin is reached)
try
  lastwarn('');
  warning('off','MyPkg:s1');
  warning('MyPkg:s1','suppressed msg');
  [m,id]=lastwarn;
  fprintf('OUT|P1|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
  warning('on','MyPkg:s1');
catch e
  fprintf('OUT|P1|ERR|id=%s\n', e.identifier);
end

% P2: lastwarn('onlymsg') sets the message and clears the identifier
try
  lastwarn('');
  lastwarn('onlymsg');
  [m,id]=lastwarn;
  fprintf('OUT|P2|msg=[%s]|id_len=%d\n', m, numel(id));
catch e
  fprintf('OUT|P2|ERR|id=%s\n', e.identifier);
end

% P3: lastwarn('') returns the pre-clear message, then reads empty
try
  lastwarn('kept msg','Kept:Id');
  prev=lastwarn('');
  [m,id]=lastwarn;
  fprintf('OUT|P3|prev=[%s]|after_msg_len=%d|after_id_len=%d\n', prev, numel(m), numel(id));
catch e
  fprintf('OUT|P3|ERR|id=%s\n', e.identifier);
end

% P4: two-argument set keeps both parts
try
  lastwarn('');
  lastwarn('set by user','Set:Id');
  [m,id]=lastwarn;
  fprintf('OUT|P4|msg=[%s]|id=[%s]\n', m, id);
catch e
  fprintf('OUT|P4|ERR|id=%s\n', e.identifier);
end

% P5: numeric input must error (R2026a raises MATLAB:string)
try
  lastwarn(5);
  fprintf('OUT|P5|NOERR\n');
catch e
  fprintf('OUT|P5|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% P6: displayed warning is still recorded (control)
try
  lastwarn('');
  warning('D:one','displayed msg');
  [m,id]=lastwarn;
  fprintf('OUT|P6|msg=[%s]|id=[%s]\n', m, id);
catch e
  fprintf('OUT|P6|ERR|id=%s\n', e.identifier);
end

% P7: promoted-to-error must NOT be recorded (same identifier as R2026a S4)
try
  lastwarn('');
  warning('error','MyPkg:e1');
  try
    warning('MyPkg:e1','promoted msg');
    fprintf('OUT|P7|NO_THROW\n');
  catch inner
    fprintf('OUT|P7|THROW|id=%s\n', inner.identifier);
  end
  s = warning('query','last');
  fprintf('OUT|P7|QUERY|id=[%s]|state=[%s]\n', s.identifier, s.state);
  warning('on','MyPkg:e1');
catch e
  fprintf('OUT|P7|ERR|id=%s\n', e.identifier);
end

disp('END tl_lastwarn_semantics');
