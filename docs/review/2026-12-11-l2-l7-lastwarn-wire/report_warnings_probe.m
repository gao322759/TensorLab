% report_warnings_probe.m -- baseline for "report warnings set" (source = warning_store).
% Emits one warning in each of the three actions so that the report set is a discriminator:
%   Display  -> pushes into warning_store  (must appear)
%   Suppress -> does NOT push              (must NOT appear)
%   AsError  -> pushes into warning_store  (must appear) and throws
% Read-only on the frozen anchor E223E4F4.
disp('BEGIN report_warnings_probe');
fprintf('TLVER|%s\n', version);

% D1: Display
try
  warning('on','all');
  warning('rp:disp','display-msg-one');
  fprintf('MARK|D1|ISSUED\n');
catch e
  fprintf('MARK|D1|ERR|id=%s\n', e.identifier);
end

% S1: Suppress (identifier switched off)
try
  warning('off','rp:supp');
  warning('rp:supp','suppressed-msg-two');
  fprintf('MARK|S1|ISSUED\n');
  warning('on','rp:supp');
catch e
  fprintf('MARK|S1|ERR|id=%s\n', e.identifier);
end

% A1: AsError (promoted) -- push happens, then it throws
try
  warning('error','rp:err');
  try
    warning('rp:err','promoted-msg-three');
    fprintf('MARK|A1|NO_THROW\n');
  catch inner
    fprintf('MARK|A1|THROW|id=%s\n', inner.identifier);
  end
  warning('on','rp:err');
catch e
  fprintf('MARK|A1|ERR|id=%s\n', e.identifier);
end

disp('END report_warnings_probe');
