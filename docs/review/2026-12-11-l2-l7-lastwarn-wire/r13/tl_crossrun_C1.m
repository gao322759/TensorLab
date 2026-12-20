% tl_crossrun_C1.m -- STATE C part 1: in ONE CLI process, clear, emit a warning, read it, exit.
% State C is cross-process by construction (two separate CLI invocations).
disp('BEGIN crossrun_C1');
lastwarn('');
warning('cr:three','cross process msg');
[m,id]=lastwarn;
fprintf('CROSSC1|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m),m,numel(id),id);
disp('END crossrun_C1');
