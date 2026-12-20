% tl_crossrun_A.m -- STATE A: two bare run() calls, nothing between them.
% Hard rule: between the two runs there is NO warning() call and NO lastwarn read.
% If a report ever says "two bare runs do/do not clear the record", it must point at THIS file.
disp('BEGIN crossrun_A');
lastwarn('');
run('cr_inner.m');
run('cr_inner.m');
[m,id]=lastwarn;
fprintf('CROSSA|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m),m,numel(id),id);
disp('END crossrun_A');
