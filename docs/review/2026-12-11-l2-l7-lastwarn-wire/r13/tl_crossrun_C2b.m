% tl_crossrun_C2b.m -- STATE C part 2, guarded: a NEW process reads lastwarn WITHOUT clearing.
% The first version passed the (possibly empty) char straight into a %s specifier and aborted with
% "fprintf: not enough input arguments for format specifier" (see r13_fprintf_empty.m), so it
% produced no observation at all. Here the text is only printed when it is non-empty.
disp('BEGIN crossrun_C2b');
[m,id]=lastwarn;
mlen=numel(m); idlen=numel(id);
fprintf('CROSSC2B|msg_len=%d|id_len=%d\n', mlen, idlen);
if mlen > 0
    fprintf('CROSSC2B|msg=[%s]\n', m);
end
if idlen > 0
    fprintf('CROSSC2B|id=[%s]\n', id);
end
disp('END crossrun_C2b');
