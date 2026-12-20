% _tl_bitcheck.m — typecast 双引号 string 形态自证 + 关键格 re 的 uint64 位模式（TL 侧）
% 自证：A=0 / B=9223372036854775808（0x8000000000000000）/ C=4609434218613702656（0x3FF8000000000000）
fprintf('TC_A_0 %.0f\n', typecast(0,"uint64"));
fprintf('TC_B_neg0 %.0f\n', typecast(-0,"uint64"));
fprintf('TC_C_1p5 %.0f\n', typecast(1.5,"uint64"));
fprintf('TC_D_cls %s\n', class(typecast(1.5,"uint64")));

y = asin(complex(-0,0));    fprintf('BZ1_asin_neg0_re %.0f\n', typecast(real(y),"uint64"));
y = asin(complex(0,0));     fprintf('BZ2_asin_pos0_re %.0f\n', typecast(real(y),"uint64"));
y = asin(complex(1e-16,0)); fprintf('BZ3_asin_1e-16_re %.0f\n', typecast(real(y),"uint64"));
y = atanh(complex(-0,0));   fprintf('BZ7_atanh_neg0_re %.0f\n', typecast(real(y),"uint64"));
y = atanh(complex(1e-16,0));fprintf('BZ8_atanh_1e-16_re %.0f\n', typecast(real(y),"uint64"));
fprintf('BIT_END\n');
