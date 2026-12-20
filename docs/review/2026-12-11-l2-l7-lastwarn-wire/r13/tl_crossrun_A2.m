% tl_crossrun_A2.m -- STATE A (discriminating): record-setting run, then a SILENT run, then read.
% Nothing is inserted between the two runs (no warning() call, no lastwarn read).
% Verdict rule: record non-empty after the silent run => survived the run boundary;
%               record empty      => cleared at the run boundary.
disp('BEGIN crossrun_A2');
lastwarn('');
run('cr_inner_a.m');
run('cr_silent.m');
[m,id]=lastwarn;
mlen=numel(m); idlen=numel(id);
fprintf('CROSSA2|msg_len=%d|id_len=%d\n', mlen, idlen);
if mlen > 0
    fprintf('CROSSA2|msg=[%s]\n', m);
end
if idlen > 0
    fprintf('CROSSA2|id=[%s]\n', id);
end
disp('END crossrun_A2');
