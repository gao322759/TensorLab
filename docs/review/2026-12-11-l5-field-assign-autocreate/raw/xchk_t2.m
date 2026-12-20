% xchk_t2.m -- independent recheck X2: x = zeros(0,3); x.a = 1;
% Key判据: size(x) == [1 1] (auto-create replaces) or [0 3] (size kept)
cnt = 0;
x = zeros(0,3);
fprintf('ASSERT|X2|size_before=%s|EXPECT=[0 3]\n', mat2str(size(x))); cnt = cnt + 1;
x.a = 1;
fprintf('ASSERT|X2|class=%s|EXPECT=double\n', class(x)); cnt = cnt + 1;
fprintf('ASSERT|X2|size=%s|EXPECT=[1 1]\n', mat2str(size(x))); cnt = cnt + 1;
fprintf('ASSERT|X2|numel=%d|EXPECT=1\n', numel(x)); cnt = cnt + 1;
fprintf('ASSERT|X2|ndims=%d|EXPECT=2\n', ndims(x)); cnt = cnt + 1;
fprintf('ASSERT|X2|isfield_a=%d|EXPECT=1\n', isfield(x,'a')); cnt = cnt + 1;
fprintf('ASSERT|X2|value_a=%s|EXPECT=1\n', mat2str(x.a)); cnt = cnt + 1;
fprintf('ASSERT_COUNT|X2|EXPECT_N=7|ACTUAL_N=%d\n', cnt);
