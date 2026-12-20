% MATLAB R2026a: negative-size constructor truth, 5 cells, one batch.
% Pure ASCII on purpose. Each cell is try/catch so one error does not abort the rest.
try
    z = zeros(-1);
    fprintf('Z1 NO_ERROR rows=%d cols=%d numel=%d cls=%s\n', size(z,1), size(z,2), numel(z), class(z));
catch err
    fprintf('Z1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    z = zeros(-1,2);
    fprintf('Z2 NO_ERROR rows=%d cols=%d numel=%d cls=%s\n', size(z,1), size(z,2), numel(z), class(z));
catch err
    fprintf('Z2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    z = zeros(2,-1);
    fprintf('Z3 NO_ERROR rows=%d cols=%d numel=%d cls=%s\n', size(z,1), size(z,2), numel(z), class(z));
catch err
    fprintf('Z3 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    o = ones(-1);
    fprintf('O1 NO_ERROR rows=%d cols=%d numel=%d cls=%s\n', size(o,1), size(o,2), numel(o), class(o));
catch err
    fprintf('O1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    r = rand(-1);
    fprintf('R1 NO_ERROR rows=%d cols=%d numel=%d cls=%s\n', size(r,1), size(r,2), numel(r), class(r));
catch err
    fprintf('R1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
fprintf('DONE\n');
