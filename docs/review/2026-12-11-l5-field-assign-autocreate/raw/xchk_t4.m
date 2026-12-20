% xchk_t4.m -- extra cell (X1 only): x = []; x.a = 1; x.b = 2;  -> appended or error?
cnt = 0;
try
    x = [];
    x.a = 1;
    x.b = 2;
    fn = fieldnames(x);
    fprintf('ASSERT|X4|appended=1|EXPECT=1\n'); cnt = cnt + 1;
    fprintf('ASSERT|X4|nfields=%d|EXPECT=2\n', numel(fn)); cnt = cnt + 1;
    fprintf('ASSERT|X4|order=%s|EXPECT=a,b\n', strjoin(fn',',')); cnt = cnt + 1;
    fprintf('ASSERT|X4|value_b=%s|EXPECT=2\n', mat2str(x.b)); cnt = cnt + 1;
catch err
    fprintf('ASSERT|X4|appended=0|EXPECT=1\n'); cnt = cnt + 1;
    fprintf('ASSERT|X4|err_id=[%s]\n', err.identifier); cnt = cnt + 1;
    fprintf('ASSERT|X4|err_msg=[%s]\n', err.message); cnt = cnt + 1;
    fprintf('ASSERT|X4|err_here=caught\n'); cnt = cnt + 1;
end
fprintf('ASSERT_COUNT|X4|EXPECT_N=4|ACTUAL_N=%d\n', cnt);
