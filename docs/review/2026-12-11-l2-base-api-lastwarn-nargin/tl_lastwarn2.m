% tl_lastwarn2.m -- TensorLab (anchor E223E4F4) lastwarn grid, parenthesised forms only
% The bare-identifier form (m = lastwarn / [m,id] = lastwarn) aborts the whole file at load
% time, see tl_lastwarn_negctl.m; that form is kept out of this grid on purpose.
disp('BEGIN tl_lastwarn2');
fprintf('TLVER|%s\n', version);

% L01 cleared state
try
  lastwarn('');
  [m,id] = lastwarn();
  fprintf('OUT|L01|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L01|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L02 warning with explicit identifier, then read
try
  lastwarn('');
  warning('MyPkg:demo1','hello world');
  [m,id] = lastwarn();
  fprintf('OUT|L02|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L02|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L03 warning with format arguments, then read
try
  lastwarn('');
  warning('MyPkg:fmt','value %d of %s',5,'x');
  [m,id] = lastwarn();
  fprintf('OUT|L03|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L03|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L04 warning without identifier, then read
try
  lastwarn('');
  warning('plain message');
  [m,id] = lastwarn();
  fprintf('OUT|L04|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L04|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L05 suppressed warning, then read
try
  lastwarn('');
  warning('off','MyPkg:supp');
  warning('MyPkg:supp','suppressed msg');
  [m,id] = lastwarn();
  fprintf('OUT|L05|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
  warning('on','MyPkg:supp');
catch e
  fprintf('OUT|L05|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
  warning('on','MyPkg:supp');
end

% L06 warning restored to on, then read
try
  warning('on','MyPkg:supp');
  warning('MyPkg:supp','restored msg');
  [m,id] = lastwarn();
  fprintf('OUT|L06|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L06|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L07 user-set last warning (msg + id)
try
  lastwarn('set by user','Set:Id');
  [m,id] = lastwarn();
  fprintf('OUT|L07|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L07|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L08 single output form
try
  mm = lastwarn();
  fprintf('OUT|L08|msg_len=%d|msg=[%s]\n', numel(mm), mm);
catch e
  fprintf('OUT|L08|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L09 clear via empty string
try
  warning('MyPkg:pre','pre clear msg');
  lastwarn('');
  [m,id] = lastwarn();
  fprintf('OUT|L09|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L09|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L10 recording works again after clear
try
  warning('MyPkg:after','after clear');
  [m,id] = lastwarn();
  fprintf('OUT|L10|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L10|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L11 set message only (identifer handling)
try
  lastwarn('onlymsg');
  [m,id] = lastwarn();
  fprintf('OUT|L11|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L11|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L12 abnormal: three numeric inputs
try
  lastwarn(1,2,3);
  fprintf('OUT|L12|NOERR\n');
catch e
  fprintf('OUT|L12|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L13 abnormal: single numeric input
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

% L15 clear form with an output argument, previous message returned
try
  lastwarn('kept msg','Kept:Id');
  fprintf('OUT|L15a|SETUP_NOERR\n');
catch e
  fprintf('OUT|L15a|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end
try
  mm2 = lastwarn('');
  [m,id] = lastwarn();
  fprintf('OUT|L15|ret_len=%d|ret=[%s]|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(mm2), mm2, numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L15|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% L16 warning issued inside another function file (cross-unit recording)
try
  lastwarn('');
  aux_warn();
  [m,id] = lastwarn();
  fprintf('OUT|L16|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|L16|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END tl_lastwarn2');
