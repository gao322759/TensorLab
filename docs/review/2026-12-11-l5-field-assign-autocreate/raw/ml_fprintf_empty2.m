% ml_fprintf_empty2.m -- R2026a counterpart of r13_fprintf_empty2.m, same ASCII cells.
disp('BEGIN fprintf_empty2_ml');
a = ''; [ra,ca] = size(a);
fprintf('U1|a_numel=%d|a_r=%d|a_c=%d|a_class=%s\n', numel(a), ra, ca, class(a));
b = char([]); [rb,cb] = size(b);
fprintf('U2|b_numel=%d|b_r=%d|b_c=%d|b_class=%s\n', numel(b), rb, cb, class(b));
try
    fprintf('U3|[%s]\n', b);
    fprintf('U3|NOERR\n');
catch e
    fprintf('U4|id=%s\n', e.identifier);
    try
        fprintf('U5|msg=[%s]|mlen=%d\n', e.message, numel(e.message));
    catch e2
        fprintf('U6|msgprint_failed|id=%s\n', e2.identifier);
    end
end
[m,id] = lastwarn; [rm,cm] = size(m);
fprintf('U7|m_numel=%d|m_r=%d|m_c=%d|m_class=%s|id_numel=%d\n', numel(m), rm, cm, class(m), numel(id));
disp('END fprintf_empty2_ml');
