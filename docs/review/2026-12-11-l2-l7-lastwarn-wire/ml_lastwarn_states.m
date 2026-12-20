% ============================================================================
% SUPERSEDED-BY: ml_lastwarn_states3.m   (REPORT.md section 6 + section 10.1)
% STATUS: VOID as a truth source. Kept in-repo ONLY as a negative control.
% Reason: v1 re-triggered the obsolete warning('once',...) inside a catch block,
%   which aborted the whole run (EXIT=1, out 242 B).
% Reason 2: its S1 read msg=[g:1] id=[] was once mis-read as "global suppression
%   recorded the identifier". That reading is VOID. v3/S10 proves that a two-part
%   identifier whose id part starts with a digit is taken wholesale as the message,
%   and g:1 belongs to the same invalid family.
% Do NOT quote any value from this file or from ml_lastwarn_states.out.txt as truth.
% ============================================================================
% ml_lastwarn_states.m -- R2026a truth: which warning states still get recorded by lastwarn
% Cases S1..S6. ASCII only, single run. Each case sets its own state.
disp('BEGIN ml_lastwarn_states');
fprintf('MLVER|%s\n', version);

% S1 global suppression: warning('off','all') then issue a warning
try
  lastwarn('');
  warning('off','all');
  warning('g:1','global off msg');
  [m,id] = lastwarn;
  fprintf('OUT|S1|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S1|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% S2 restoring all modes: does it also clear the recorded last warning?
try
  warning('on','all');
  [m,id] = lastwarn;
  fprintf('OUT|S2|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S2|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% S3 once mode: second occurrence is suppressed -- is it recorded?
try
  lastwarn('');
  warning('once','o:1');
  warning('o:1','once first');
  warning('o:1','once second');
  [m,id] = lastwarn;
  fprintf('OUT|S3|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
  warning('on','o:1');
catch e
  fprintf('OUT|S3|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
  warning('on','o:1');
end

% S4 warning promoted to error: recorded before throwing?
try
  lastwarn('');
  warning('error','e:1');
  try
    warning('e:1','promoted msg');
  catch inner
    fprintf('OUT|S4|INNER|id=%s|msg=[%s]\n', inner.identifier, inner.message);
  end
  [m,id] = lastwarn;
  fprintf('OUT|S4|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S4|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% S5 restore the promoted identifier, then read again
try
  warning('on','e:1');
  [m,id] = lastwarn;
  fprintf('OUT|S5|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S5|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

% S6 does clearing variables wipe the recorded warning?
try
  clear;
  [m,id] = lastwarn;
  fprintf('OUT|S6|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S6|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end

disp('END ml_lastwarn_states');
