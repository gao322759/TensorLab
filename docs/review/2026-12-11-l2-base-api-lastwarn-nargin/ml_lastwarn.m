% ml_lastwarn.m -- R2026a truth grid for lastwarn (ASCII only, single run, sequential)
% Grid cases L01..L16; each case is self-setup so the result does not depend on history
% except where the case is *about* sequence (L07/L09/L11/L12..L14 state retention).
disp('BEGIN ml_lastwarn');
fprintf('MLVER|%s\n', version);

% L01 cleared state
try
  lastwarn('');
  [m,id] = lastwarn;
  fprintf('OUT|L01|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L01|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L02 warning with explicit identifier
try
  lastwarn('');
  warning('MyPkg:demo1','hello world');
  [m,id] = lastwarn;
  fprintf('OUT|L02|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L02|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L03 warning with format arguments
try
  lastwarn('');
  warning('MyPkg:fmt','value %d of %s',5,'x');
  [m,id] = lastwarn;
  fprintf('OUT|L03|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L03|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L04 warning without identifier
try
  lastwarn('');
  warning('plain message');
  [m,id] = lastwarn;
  fprintf('OUT|L04|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L04|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L05 suppressed warning (warning off for that id) -- is it recorded?
try
  lastwarn('');
  warning('off','MyPkg:supp');
  warning('MyPkg:supp','suppressed msg');
  [m,id] = lastwarn;
  fprintf('OUT|L05|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
  warning('on','MyPkg:supp');
catch e
  fprintf('OUT|L05|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
  warning('on','MyPkg:supp');
end

% L06 warning restored to on
try
  warning('on','MyPkg:supp');
  warning('MyPkg:supp','restored msg');
  [m,id] = lastwarn;
  fprintf('OUT|L06|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L06|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L07 user-set last warning (msg + id)
try
  lastwarn('set by user','Set:Id');
  [m,id] = lastwarn;
  fprintf('OUT|L07|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L07|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L08 single output form
try
  mm = lastwarn;
  fprintf('OUT|L08|msg_len=%d|msg=[%s]\n', numel(mm), mm);
catch e
  fprintf('OUT|L08|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L09 clear via empty string
try
  lastwarn('');
  [m,id] = lastwarn;
  fprintf('OUT|L09|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L09|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L10 recording works again after clear
try
  warning('MyPkg:after','after clear');
  [m,id] = lastwarn;
  fprintf('OUT|L10|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L10|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L11 set message only (what happens to the identifier?)
try
  lastwarn('onlymsg');
  [m,id] = lastwarn;
  fprintf('OUT|L11|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L11|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L12 abnormal: too many input arguments (numeric)
try
  lastwarn(1,2,3);
  fprintf('OUT|L12|NOERR\n');
catch e
  fprintf('OUT|L12|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L13 abnormal: numeric input
try
  lastwarn(5);
  fprintf('OUT|L13|NOERR\n');
catch e
  fprintf('OUT|L13|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L14 abnormal: three char inputs
try
  lastwarn('a','b','c');
  fprintf('OUT|L14|NOERR\n');
catch e
  fprintf('OUT|L14|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L15 clear form with an output argument
try
  lastwarn('kept msg','Kept:Id');
  mm2 = lastwarn('');
  [m,id] = lastwarn;
  fprintf('OUT|L15|ret_len=%d|ret=[%s]|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(mm2), mm2, numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L15|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L16 warning issued inside another function file (cross-unit recording)
try
  lastwarn('');
  aux_warn();
  [m,id] = lastwarn;
  fprintf('OUT|L16|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L16|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END ml_lastwarn');
