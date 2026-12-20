% w4_d12_bitprobe_tl.m — W4 窗后追加位探针：确认 D1(Inf*1i) / D2(1i*Inf) 的 re 为精确 +0
% 自证：+0 -> 0 ; -0 -> 9223372036854775808 (0x8000000000000000)
fprintf('SC_pos0 %.0f\n', typecast(0,"uint64"));
fprintf('SC_neg0 %.0f\n', typecast(-0,"uint64"));

v1 = Inf*1i;
fprintf('D1 re=%.17g im=%.17g\n', real(v1), imag(v1));
fprintf('D1_re_bits %.0f\n', typecast(real(v1),"uint64"));
fprintf('D1_im_bits %.0f\n', typecast(imag(v1),"uint64"));
fprintf('D1_inv_re %.17g\n', 1/real(v1));
fprintf('D1_inv_im %.17g\n', 1/imag(v1));

v2 = 1i*Inf;
fprintf('D2 re=%.17g im=%.17g\n', real(v2), imag(v2));
fprintf('D2_re_bits %.0f\n', typecast(real(v2),"uint64"));
fprintf('D2_im_bits %.0f\n', typecast(imag(v2),"uint64"));
fprintf('D2_inv_re %.17g\n', 1/real(v2));
fprintf('D2_inv_im %.17g\n', 1/imag(v2));

fprintf('D12_BIT_END\n');
