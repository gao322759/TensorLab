% _tl_typecast_probe.m — typecast 位级能力自证（TL 侧；不支持就降级，禁默默降级）
% 判据：A=0；B=9223372036854775808（2^63，double 可精确表示）；C=4607182418800017408（0x3FF0000000000000）
fprintf('TC_A %s\n', num2str(typecast(0,'uint64')));
fprintf('TC_B %s\n', num2str(typecast(-0,'uint64')));
fprintf('TC_C %s\n', num2str(typecast(1,'uint64')));
fprintf('TC_D cls=%s\n', class(typecast(1,'uint64')));
fprintf('TC_END\n');
