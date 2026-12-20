% tl_crossrun_B.m -- STATE B (confound control): same two run() calls, with a deliberately
% inserted block between them: warning('on','all') + warning('query','last') + one lastwarn read.
% The ONLY difference from state A is that inserted block, therefore B must NEVER be reported
% as evidence about "bare double run" behaviour. B exists to show what the confound itself does.
disp('BEGIN crossrun_B');
lastwarn('');
run('cr_inner.m');
warning('on','all');
s=warning('query','last');
fprintf('CROSSB|mid_id=[%s]|mid_state=[%s]\n', s.identifier, s.state);
tmp=lastwarn;
fprintf('CROSSB|mid_msg_len=%d\n', numel(tmp));
run('cr_inner.m');
[m,id]=lastwarn;
fprintf('CROSSB|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m),m,numel(id),id);
disp('END crossrun_B');
