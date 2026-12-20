% tl_crossrun_B2.m -- STATE B (confound control, discriminating): same two runs as A2, but a
% deliberately inserted block between them: warning('on','all') + warning('query','last') + one
% lastwarn read. Only the inserted block differs from A2, so B2 must never stand in for A2.
disp('BEGIN crossrun_B2');
lastwarn('');
run('cr_inner_a.m');
warning('on','all');
s=warning('query','last');
fprintf('CROSSB2|mid_id=[%s]|mid_state=[%s]\n', s.identifier, s.state);
tmp=lastwarn;
fprintf('CROSSB2|mid_msg_len=%d\n', numel(tmp));
run('cr_silent.m');
[m,id]=lastwarn;
mlen=numel(m); idlen=numel(id);
fprintf('CROSSB2|msg_len=%d|id_len=%d\n', mlen, idlen);
if mlen > 0
    fprintf('CROSSB2|msg=[%s]\n', m);
end
if idlen > 0
    fprintf('CROSSB2|id=[%s]\n', id);
end
disp('END crossrun_B2');
