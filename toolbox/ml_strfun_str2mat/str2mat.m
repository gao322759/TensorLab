function s = str2mat(a, b)
%STR2MAT Form a character matrix from strings (legacy).
%   S = STR2MAT(A,B) forms a character matrix with one row per input string,
%   padded with spaces to the longest input.
%
%   Clean-room implementation.  Documented gap: exactly two non-empty input
%   strings are supported (file functions cannot accept a variable number of
%   inputs).

    da = double(a);
    db = double(b);
    na = numel(da);
    nb = numel(db);
    if na == 0 || nb == 0
        error('MATLAB:str2mat:emptyInput', 'Empty strings are not supported.');
    end
    maxlen = na;
    if nb > maxlen
        maxlen = nb;
    end
    % Desired character matrix D: row 1 = A padded, row 2 = B padded.
    codes = zeros(2, maxlen) + 32;
    for i = 1:na
        codes(1, i) = da(i);
    end
    for i = 1:nb
        codes(2, i) = db(i);
    end
    % RunMat CHAR(N) fills row-major and reshapes, so pass N whose row-major
    % linear order equals D's column-major linear order.
    dcm = zeros(1, 2 * maxlen);
    p = 0;
    for j = 1:maxlen
        p = p + 1;
        dcm(p) = codes(1, j);
        p = p + 1;
        dcm(p) = codes(2, j);
    end
    % Fill N in row-major order: row 1 = dcm(1:maxlen), row 2 = dcm(maxlen+1:end).
    n = zeros(2, maxlen);
    for j = 1:maxlen
        n(1, j) = dcm(j);
        n(2, j) = dcm(maxlen + j);
    end
    s = char(n);
end
