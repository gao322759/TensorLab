% tl_after_warn_read.m -- decisive grid: read lastwarn right after a warning was displayed
warning('MyPkg:t','ttt');
m = lastwarn();
fprintf('POSTWARN|numel=%d|msg=[%s]\n', numel(m), m);
[m2, id2] = lastwarn();
fprintf('POSTWARN2|numel_m=%d|numel_id=%d\n', numel(m2), numel(id2));
