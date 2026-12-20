% _tl_realpath.m — TL 实数路径现值（用于判定「im==0 前置分流到实数路径」能否直接达标）
p = typecast(asin(1e-16),"uint32");  fprintf('R1_asin_1e-16 lo=%.0f hi=%.0f isreal=%d\n', p(1), p(2), isreal(asin(1e-16)));
p = typecast(asin(-0),"uint32");     fprintf('R2_asin_neg0 lo=%.0f hi=%.0f isreal=%d\n', p(1), p(2), isreal(asin(-0)));
p = typecast(atanh(1e-16),"uint32"); fprintf('R3_atanh_1e-16 lo=%.0f hi=%.0f isreal=%d\n', p(1), p(2), isreal(atanh(1e-16)));
p = typecast(atanh(-0),"uint32");    fprintf('R4_atanh_neg0 lo=%.0f hi=%.0f isreal=%d\n', p(1), p(2), isreal(atanh(-0)));
q = asin(Inf);  fprintf('R5_asin_Inf re=%.17g im=%.17g isreal=%d\n', real(q), imag(q), isreal(q));
q = atanh(Inf); fprintf('R6_atanh_Inf re=%.17g im=%.17g isreal=%d\n', real(q), imag(q), isreal(q));
fprintf('REALPATH_END\n');
