% ml_lastwarn_states3.m -- R2026a truth (v3): valid two-part identifiers only
% v2 failed because identifiers whose id part starts with a digit ('s:1','e:1') are rejected
% by warning('off'|'error'|'on', ...). v3 uses letter-initial id parts.
disp('BEGIN ml_lastwarn_states3');
fprintf('MLVER|%s\n', version);

% S10 identifier validity control: is 's:1' treated as a message instead of an id?
try
  lastwarn('');
  warning('s:1','payload text');
  [m,id] = lastwarn;
  fprintf('OUT|S10|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S10|ERR|id=%s\n', e.identifier);
end

% S1 global suppression with a well-formed identifier
try
  lastwarn('');
  warning('off','all');
  warning('MyPkg:g1','global off msg');
  [m,id] = lastwarn;
  fprintf('OUT|S1|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S1|ERR|id=%s\n', e.identifier);
end

% S2 restore all, read again
try
  warning('on','all');
  [m,id] = lastwarn;
  fprintf('OUT|S2|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S2|ERR|id=%s\n', e.identifier);
end

% S4 promoted to error, then read
try
  lastwarn('');
  warning('error','MyPkg:e1');
  try
    warning('MyPkg:e1','promoted msg');
    fprintf('OUT|S4|NO_THROW\n');
  catch inner
    fprintf('OUT|S4|THROW|id=%s\n', inner.identifier);
  end
  [m,id] = lastwarn;
  fprintf('OUT|S4|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S4|ERR|id=%s\n', e.identifier);
end

% S5 restore promoted identifier, read again
try
  warning('on','MyPkg:e1');
  [m,id] = lastwarn;
  fprintf('OUT|S5|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S5|ERR|id=%s\n', e.identifier);
end

% S7 identifier-specific off, then a warning on that identifier
try
  lastwarn('');
  warning('off','MyPkg:s1');
  warning('MyPkg:s1','suppressed msg');
  [m,id] = lastwarn;
  fprintf('OUT|S7|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
  warning('on','MyPkg:s1');
catch e
  fprintf('OUT|S7|ERR|id=%s\n', e.identifier);
end

% S6 clear variables, read again
try
  clear;
  [m,id] = lastwarn;
  fprintf('OUT|S6|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S6|ERR|id=%s\n', e.identifier);
end

disp('END ml_lastwarn_states3');
