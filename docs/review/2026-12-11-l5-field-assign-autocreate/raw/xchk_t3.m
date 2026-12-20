% xchk_t3.m -- independent recheck X3: y = 5; y.a = 1;  (inside try/catch)
% Prints identifier, UTF-8 byte length of err.message, and sha256 of those UTF-8 bytes.
cnt = 0;
errored = 0;
eid = '';
emsg = '';
try
    y = 5;
    y.a = 1;
catch err
    errored = 1;
    eid = err.identifier;
    emsg = err.message;
end
fprintf('ASSERT|X3|errored=%d|EXPECT=1\n', errored); cnt = cnt + 1;
fprintf('ASSERT|X3|err_id=[%s]\n', eid); cnt = cnt + 1;

b = unicode2native(emsg, 'UTF-8');
fprintf('ASSERT|X3|msg_bytes_utf8=%d\n', numel(b)); cnt = cnt + 1;
fprintf('ASSERT|X3|msg_chars=%d\n', numel(emsg)); cnt = cnt + 1;

hex = 'UNAVAILABLE';
src = 'none';
try
    h = System.Security.Cryptography.SHA256.Create();
    hb = h.ComputeHash(b);
    u = uint8(hb);
    hex = lower(reshape(dec2hex(u,2)',1,[]));
    src = 'dotnet';
catch
    try
        md = java.security.MessageDigest.getInstance('SHA-256');
        d = md.digest(b);
        hex = lower(reshape(dec2hex(typecast(d,'uint8'),2)',1,[]));
        src = 'java';
    catch
        hex = 'UNAVAILABLE';
        src = 'none';
    end
end
fprintf('ASSERT|X3|msg_sha256=%s|src=%s\n', hex, src); cnt = cnt + 1;
fprintf('ASSERT|X3|msg_utf8_hex=%s\n', lower(reshape(dec2hex(b,2)',1,[]))); cnt = cnt + 1;
fprintf('ASSERT_COUNT|X3|EXPECT_N=6|ACTUAL_N=%d\n', cnt);
