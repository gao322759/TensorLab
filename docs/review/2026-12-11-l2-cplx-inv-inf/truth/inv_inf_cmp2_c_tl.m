% inv_inf_cmp2_c.m — CMP 第二批补充：complex(re,im) 直构（绕过任何实标量×复数构造）
fprintf('PROBE=inv_inf_cmp2_c\n');
fprintf('MATLABVER=%s\n', version);

x = complex(0,1e16); y = asin(x);
fprintf('IN CMP-A6c fn=asin EXPR=asin(complex(0,1e16)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A6c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A6c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,-1e16); y = asin(x);
fprintf('IN CMP-A7c fn=asin EXPR=asin(complex(0,-1e16)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A7c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A7c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(1,1e16); y = asin(x);
fprintf('IN CMP-A8c fn=asin EXPR=asin(complex(1,1e16)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A8c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A8c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(Inf,1); y = asin(x);
fprintf('IN CMP-A9c fn=asin EXPR=asin(complex(Inf,1)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A9c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A9c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(Inf,1e16); y = asin(x);
fprintf('IN CMP-A10c fn=asin EXPR=asin(complex(Inf,1e16)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-A10c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-A10c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,1e16); y = atanh(x);
fprintf('IN CMP-B6c fn=atanh EXPR=atanh(complex(0,1e16)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B6c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B6c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(0,-1e16); y = atanh(x);
fprintf('IN CMP-B7c fn=atanh EXPR=atanh(complex(0,-1e16)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B7c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B7c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(1,1e16); y = atanh(x);
fprintf('IN CMP-B8c fn=atanh EXPR=atanh(complex(1,1e16)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B8c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B8c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(Inf,1); y = atanh(x);
fprintf('IN CMP-B9c fn=atanh EXPR=atanh(complex(Inf,1)) inre=%.17g inim=%.17g ininvre=%.17g inisreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B9c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B9c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

x = complex(Inf,1e16); y = atanh(x);
fprintf('IN CMP-B10c fn=atanh EXPR=atanh(complex(Inf,1e16)) inre=%.17g inim=%.17g ininvre=%.17g isreal=%d\n', real(x), imag(x), 1/real(x), isreal(x));
fprintf('OUT CMP-B10c re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(y), imag(y), 1/real(y), isreal(y), class(y));
q = typecast(real(y), "uint32"); r = typecast(imag(y), "uint32");
fprintf('BITS CMP-B10c re_lo=%.0f re_hi=%.0f im_lo=%.0f im_hi=%.0f\n', q(1), q(2), r(1), r(2));

fprintf('PROBE_END=inv_inf_cmp2_c\n');
