% ml_fprintf_empty.m -- R2026a ground truth for the same question r13_fprintf_empty.m asks on TL:
% does fprintf('%s', <empty char>) abort with "not enough input arguments for format specifier",
% or does it print an empty string? Locale note: this file prints ASCII only.
disp('BEGIN fprintf_empty_ml');
a = '';
try
    fprintf('T1|[%s]\n', a);
catch e
    fprintf('T1|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end
b = char([]);
try
    fprintf('T2|[%s]\n', b);
catch e
    fprintf('T2|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end
fprintf('T0|class_a=%s|size_a=%s|numel_a=%d\n', class(a), mat2str(size(a)), numel(a));
fprintf('T0|class_b=%s|size_b=%s|numel_b=%d\n', class(b), mat2str(size(b)), numel(b));
try
    fprintf('T5|[%s]\n', '');
catch e
    fprintf('T5|ERR|id=%s|msg=[%s]\n', e.identifier, e.message);
end
disp('END fprintf_empty_ml');
