% xchk_t3b.m -- same cell as xchk_t3 (y = 5; y.a = 1;), PLUS the locale provenance recorded
% inside the SAME process and the SAME run, so the message fingerprint and the locale that
% produced it are one single observation (no after-the-fact locale guess).
cnt = 0;

fprintf('ASSERT|X3B|locale_messages=[%s]\n', feature('locale').messages); cnt = cnt + 1;
fprintf('ASSERT|X3B|culture_name=[%s]\n', char(System.Globalization.CultureInfo.CurrentCulture.Name)); cnt = cnt + 1;
fprintf('ASSERT|X3B|default_charset=[%s]\n', feature('DefaultCharacterSet')); cnt = cnt + 1;
fprintf('ASSERT|X3B|sampled_at=%s\n', datestr(now, 'yyyy-mm-ddTHH:MM:SS')); cnt = cnt + 1;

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
fprintf('ASSERT|X3B|errored=%d|EXPECT=1\n', errored); cnt = cnt + 1;
fprintf('ASSERT|X3B|err_id=[%s]\n', eid); cnt = cnt + 1;

b = unicode2native(emsg, 'UTF-8');
fprintf('ASSERT|X3B|msg_bytes_utf8=%d\n', numel(b)); cnt = cnt + 1;
fprintf('ASSERT|X3B|msg_chars=%d\n', numel(emsg)); cnt = cnt + 1;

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
fprintf('ASSERT|X3B|msg_sha256=%s|src=%s\n', hex, src); cnt = cnt + 1;
fprintf('ASSERT|X3B|msg_utf8_hex=%s\n', lower(reshape(dec2hex(b,2)',1,[]))); cnt = cnt + 1;
fprintf('ASSERT_COUNT|X3B|EXPECT_N=10|ACTUAL_N=%d\n', cnt);
