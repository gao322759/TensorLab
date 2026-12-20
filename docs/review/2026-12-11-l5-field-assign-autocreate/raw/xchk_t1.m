% xchk_t1.m -- independent recheck X1: x = []; x.a = 1;
% ASCII-only source. Printed anchors are ASCII; message text never printed here.
cnt = 0;
x = [];
x.a = 1;
fprintf('ASSERT|X1|class=%s|EXPECT=double\n', class(x)); cnt = cnt + 1;
fprintf('ASSERT|X1|size=%s|EXPECT=[1 1]\n', mat2str(size(x))); cnt = cnt + 1;
fprintf('ASSERT|X1|numel=%d|EXPECT=1\n', numel(x)); cnt = cnt + 1;
fprintf('ASSERT|X1|ndims=%d|EXPECT=2\n', ndims(x)); cnt = cnt + 1;
fprintf('ASSERT|X1|isfield_a=%d|EXPECT=1\n', isfield(x,'a')); cnt = cnt + 1;
fprintf('ASSERT|X1|value_a=%s|EXPECT=1\n', mat2str(x.a)); cnt = cnt + 1;
fprintf('ASSERT_COUNT|X1|EXPECT_N=6|ACTUAL_N=%d\n', cnt);
