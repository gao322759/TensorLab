% ============================================================================
% SUPERSEDED-BY: ml_lastwarn_states3.m   (REPORT.md section 6 + section 10.1)
% STATUS: VOID as a truth source. Kept in-repo ONLY as a negative control.
% Reason: v2 used identifiers whose id part starts with a digit (s:1 / e:1), so every
%   warning(...) call took the MATLAB:warning:unknownSettingOrId branch and the run
%   never exercised the state machine (out 448 B, no throw).
% Do NOT quote any value from this file or from ml_lastwarn_states2.out.txt as truth.
% ============================================================================
% ml_lastwarn_states2.m -- R2026a truth (v2): state-specific recording, each step isolated
% v1 aborted because 'once' is obsolete in R2026a and the catch block itself threw.
disp('BEGIN ml_lastwarn_states2');
fprintf('MLVER|%s\n', version);

% S8 'once' mode: still accepted in R2026a?
try
  warning('once','o:1');
  fprintf('OUT|S8|ONCE_ACCEPTED\n');
catch e
  fprintf('OUT|S8|ERR|id=%s\n', e.identifier);
end

% S1 global suppression, then a warning, then read
try
  lastwarn('');
  warning('off','all');
  warning('g:1','global off msg');
  [m,id] = lastwarn;
  fprintf('OUT|S1|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S1|ERR|id=%s\n', e.identifier);
end

% S2 restore all, then read again
try
  warning('on','all');
  [m,id] = lastwarn;
  fprintf('OUT|S2|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S2|ERR|id=%s\n', e.identifier);
end

% S4 warning promoted to error, then read
try
  lastwarn('');
  warning('error','e:1');
  try
    warning('e:1','promoted msg');
    fprintf('OUT|S4|NO_THROW\n');
  catch inner
    fprintf('OUT|S4|THROW|id=%s\n', inner.identifier);
  end
  [m,id] = lastwarn;
  fprintf('OUT|S4|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S4|ERR|id=%s\n', e.identifier);
end

% S5 restore the promoted identifier, then read
try
  warning('on','e:1');
  [m,id] = lastwarn;
  fprintf('OUT|S5|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S5|ERR|id=%s\n', e.identifier);
end

% S6 clear variables, then read
try
  clear;
  [m,id] = lastwarn;
  fprintf('OUT|S6|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S6|ERR|id=%s\n', e.identifier);
end

% S7 identifier-specific off, then a warning on that identifier, then read
try
  lastwarn('');
  warning('off','s:1');
  warning('s:1','suppressed msg');
  [m,id] = lastwarn;
  fprintf('OUT|S7|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
  warning('on','s:1');
catch e
  fprintf('OUT|S7|ERR|id=%s\n', e.identifier);
end

% S9 does restoring an identifier wipe the record?
try
  [m,id] = lastwarn;
  fprintf('OUT|S9|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
  fprintf('OUT|S9|ERR|id=%s\n', e.identifier);
end

disp('END ml_lastwarn_states2');
