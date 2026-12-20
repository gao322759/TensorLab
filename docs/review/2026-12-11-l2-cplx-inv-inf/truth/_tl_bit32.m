% _tl_bit32.m — 位级精确对照（uint32 双字，规避 %.0f 对 uint64 的 double 化丢精度）
% 自证：1.5 -> low=0 high=1073217536（0x3FF80000）
p = typecast(1.5,"uint32"); fprintf('SC_1p5 lo=%.0f hi=%.0f\n', p(1), p(2));
p = typecast(-0,"uint32");  fprintf('SC_neg0 lo=%.0f hi=%.0f\n', p(1), p(2));
p = typecast(1e-16,"uint32"); fprintf('SC_1e-16 lo=%.0f hi=%.0f\n', p(1), p(2));
y = asin(complex(-0,0));     p = typecast(real(y),"uint32"); fprintf('BZ1_asin_neg0 lo=%.0f hi=%.0f\n', p(1), p(2));
y = asin(complex(0,0));      p = typecast(real(y),"uint32"); fprintf('BZ2_asin_pos0 lo=%.0f hi=%.0f\n', p(1), p(2));
y = asin(complex(1e-16,0));  p = typecast(real(y),"uint32"); fprintf('BZ3_asin_1e-16 lo=%.0f hi=%.0f\n', p(1), p(2));
y = asin(complex(-1e-16,0)); p = typecast(real(y),"uint32"); fprintf('BZ4_asin_neg1e-16 lo=%.0f hi=%.0f\n', p(1), p(2));
y = atanh(complex(-0,0));    p = typecast(real(y),"uint32"); fprintf('BZ7_atanh_neg0 lo=%.0f hi=%.0f\n', p(1), p(2));
y = atanh(complex(1e-16,0)); p = typecast(real(y),"uint32"); fprintf('BZ8_atanh_1e-16 lo=%.0f hi=%.0f\n', p(1), p(2));
fprintf('BIT32_END\n');
