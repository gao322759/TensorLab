% r13_fprintf_empty.m -- minimal reproduction of the C2 abort, so the failure can be attributed
% to the implementation or to my probe instead of being guessed.
% T1: 1x0 char into %s   T2: 0x0 char into %s
% T3: lengths of a fresh-process lastwarn   T4: the exact shape of the failing C2 line
disp('BEGIN fprintf_empty');
a = '';
try
    fprintf('T1|[%s]\n', a);
catch e
    fprintf('T1|ERR|id=%s\n', e.identifier);
end
b = char([]);
try
    fprintf('T2|[%s]\n', b);
catch e
    fprintf('T2|ERR|id=%s\n', e.identifier);
end
[m,id] = lastwarn;
fprintf('T3|msg_len=%d|id_len=%d|class_m=%s|class_id=%s\n', numel(m), numel(id), class(m), class(id));
try
    fprintf('T4|msg_len=%d|msg=[%s]|id_len=%d|id=[%s]\n', numel(m), m, numel(id), id);
catch e
    fprintf('T4|ERR|id=%s\n', e.identifier);
end
disp('END fprintf_empty');
