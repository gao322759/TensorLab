% inv_inf_cmp.m — CMP 第一批：与 Inf*1i 构造直接相关的 10 格（CMP-A1..A5 / CMP-B1..B5）
fprintf('PROBE=inv_inf_cmp\n');
fprintf('MATLABVER=%s\n', version);
p0 = typecast(1.5, "uint32"); fprintf('SC_1p5 lo=%.0f hi=%.0f\n', p0(1), p0(2));

x = Inf*1i; y = asin(x);
fprintf('IN CMP-A1 fn=asin EXPR=asin(Inf*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A1 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A1 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = -Inf*1i; y = asin(x);
fprintf('IN CMP-A2 fn=asin EXPR=asin(-Inf*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A2 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A2 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = Inf+Inf*1i; y = asin(x);
fprintf('IN CMP-A3 fn=asin EXPR=asin(Inf+Inf*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A3 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A3 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = (Inf*1i)*1i; y = asin(x);
fprintf('IN CMP-A4 fn=asin EXPR=asin((Inf*1i)*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A4 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A4 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = NaN*1i; y = asin(x);
fprintf('IN CMP-A5 fn=asin EXPR=asin(NaN*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A5 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A5 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = Inf*1i; y = atanh(x);
fprintf('IN CMP-B1 fn=atanh EXPR=atanh(Inf*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B1 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B1 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = -Inf*1i; y = atanh(x);
fprintf('IN CMP-B2 fn=atanh EXPR=atanh(-Inf*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B2 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B2 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = Inf+Inf*1i; y = atanh(x);
fprintf('IN CMP-B3 fn=atanh EXPR=atanh(Inf+Inf*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B3 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B3 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = (Inf*1i)*1i; y = atanh(x);
fprintf('IN CMP-B4 fn=atanh EXPR=atanh((Inf*1i)*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B4 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B4 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = NaN*1i; y = atanh(x);
fprintf('IN CMP-B5 fn=atanh EXPR=atanh(NaN*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B5 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B5 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

fprintf('PROBE_END=inv_inf_cmp\n');
