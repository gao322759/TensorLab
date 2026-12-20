% inv_inf_cmp2.m — CMP 第二批：CMP-A6..A10 / CMP-B6..B10（按清单原表达式）
fprintf('PROBE=inv_inf_cmp2\n');
fprintf('MATLABVER=%s\n', version);
p0 = typecast(1.5, "uint32"); fprintf('SC_1p5 lo=%.0f hi=%.0f\n', p0(1), p0(2));

x = 1e16*1i; y = asin(x);
fprintf('IN CMP-A6 fn=asin EXPR=asin(1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A6 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A6 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = -1e16*1i; y = asin(x);
fprintf('IN CMP-A7 fn=asin EXPR=asin(-1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A7 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A7 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = 1+1e16*1i; y = asin(x);
fprintf('IN CMP-A8 fn=asin EXPR=asin(1+1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A8 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A8 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = Inf+1i; y = asin(x);
fprintf('IN CMP-A9 fn=asin EXPR=asin(Inf+1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A9 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A9 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = Inf+1e16*1i; y = asin(x);
fprintf('IN CMP-A10 fn=asin EXPR=asin(Inf+1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A10 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A10 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = 1e16*1i; y = atanh(x);
fprintf('IN CMP-B6 fn=atanh EXPR=atanh(1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B6 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B6 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = -1e16*1i; y = atanh(x);
fprintf('IN CMP-B7 fn=atanh EXPR=atanh(-1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B7 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B7 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = 1+1e16*1i; y = atanh(x);
fprintf('IN CMP-B8 fn=atanh EXPR=atanh(1+1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B8 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B8 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = Inf+1i; y = atanh(x);
fprintf('IN CMP-B9 fn=atanh EXPR=atanh(Inf+1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B9 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B9 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = Inf+1e16*1i; y = atanh(x);
fprintf('IN CMP-B10 fn=atanh EXPR=atanh(Inf+1e16*1i) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B10 re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B10 re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

fprintf('PROBE_END=inv_inf_cmp2\n');
