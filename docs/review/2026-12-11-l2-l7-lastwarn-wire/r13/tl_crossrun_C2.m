% tl_crossrun_C2.m -- STATE C part 2: a NEW process reads lastwarn WITHOUT clearing it first.
% OBSERVATION ONLY. A per-process static cannot survive process exit, so whatever this prints
% cannot be promoted to a semantic conclusion about same-session behaviour.
disp('BEGIN crossrun_C2');
[m,id]=lastwarn;
fprintf('CROSSC2|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m),m,numel(id),id);
disp('END crossrun_C2');
