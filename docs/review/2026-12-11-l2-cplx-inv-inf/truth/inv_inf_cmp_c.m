% inv_inf_cmp_c.m — CMP 第一批补充：用 complex(re,im) 直接构造，绕过 Inf*1i 的标量×复数构造缺陷
fprintf('PROBE=inv_inf_cmp_c\n');
fprintf('MATLABVER=%s\n', version);

x = complex(0,Inf); y = asin(x);
fprintf('IN CMP-A1c fn=asin EXPR=asin(complex(0,Inf)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A1c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A1c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,-Inf); y = asin(x);
fprintf('IN CMP-A2c fn=asin EXPR=asin(complex(0,-Inf)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A2c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A2c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(Inf,Inf); y = asin(x);
fprintf('IN CMP-A3c fn=asin EXPR=asin(complex(Inf,Inf)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A3c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A3c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(-Inf,0); y = asin(x);
fprintf('IN CMP-A4c fn=asin EXPR=asin(complex(-Inf,0)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A4c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A4c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,NaN); y = asin(x);
fprintf('IN CMP-A5c fn=asin EXPR=asin(complex(0,NaN)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A5c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A5c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,Inf); y = atanh(x);
fprintf('IN CMP-B1c fn=atanh EXPR=atanh(complex(0,Inf)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B1c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B1c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,-Inf); y = atanh(x);
fprintf('IN CMP-B2c fn=atanh EXPR=atanh(complex(0,-Inf)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B2c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B2c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(Inf,Inf); y = atanh(x);
fprintf('IN CMP-B3c fn=atanh EXPR=atanh(complex(Inf,Inf)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B3c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B3c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(-Inf,0); y = atanh(x);
fprintf('IN CMP-B4c fn=atanh EXPR=atanh(complex(-Inf,0)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B4c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B4c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,NaN); y = atanh(x);
fprintf('IN CMP-B5c fn=atanh EXPR=atanh(complex(0,NaN)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B5c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B5c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

fprintf('PROBE_END=inv_inf_cmp_c\n');
