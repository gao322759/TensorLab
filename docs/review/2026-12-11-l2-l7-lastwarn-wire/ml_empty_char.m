% ml_empty_char.m -- R2026a truth for the EMPTY-CHAR form of lastwarn.
% Two states: (S1) never warned in this session; (S2) set then cleared.
% Also non-empty numel and the identifier half, so the shape rule is nailed.
disp('BEGIN ml_empty_char');
fprintf('MLVER|%s\n', version);

% S1: never warned (fresh process)
m0 = lastwarn;
fprintf('S1|class=%s|size=%s|numel=%d|isempty=%d|ischar=%d\n', ...
    class(m0), mat2str(size(m0)), numel(m0), isempty(m0), ischar(m0));

% S1b: both outputs, never warned
[m0b, id0b] = lastwarn;
fprintf('S1b|msg_class=%s|msg_size=%s|msg_numel=%d|id_class=%s|id_size=%s|id_numel=%d\n', ...
    class(m0b), mat2str(size(m0b)), numel(m0b), class(id0b), mat2str(size(id0b)), numel(id0b));

% S2: set then cleared
lastwarn('kept msg', 'Kept:Id');
lastwarn('');
m1 = lastwarn;
fprintf('S2|class=%s|size=%s|numel=%d|isempty=%d|ischar=%d\n', ...
    class(m1), mat2str(size(m1)), numel(m1), isempty(m1), ischar(m1));

% S2b: set then cleared, both outputs
[m1b, id1b] = lastwarn;
fprintf('S2b|msg_class=%s|msg_size=%s|msg_numel=%d|id_class=%s|id_size=%s|id_numel=%d\n', ...
    class(m1b), mat2str(size(m1b)), numel(m1b), class(id1b), mat2str(size(id1b)), numel(id1b));

% S3: non-empty char numel must equal the character count
lastwarn('abc');
m2 = lastwarn;
fprintf('S3|class=%s|size=%s|numel=%d|m=[%s]\n', class(m2), mat2str(size(m2)), numel(m2), m2);

% S4: single-arg set clears the identifier; shape of that empty id
lastwarn('onlymsg');
[m3, id3] = lastwarn;
fprintf('S4|msg_numel=%d|id_class=%s|id_size=%s|id_numel=%d\n', numel(m3), class(id3), mat2str(size(id3)), numel(id3));

% S5: L05 composite predicate the gate should use
lastwarn('');
q = lastwarn;
fprintf('S5|pred_numel_ischar=%d\n', (numel(q) == 0) && ischar(q));

disp('END ml_empty_char');
