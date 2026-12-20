% exact0-rule probe (TL): same cells as ml_exact0.m
try
  z = complex(Inf,Inf)*complex(0,0);
  fprintf('P1 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P1 ERR %s\n', e.identifier);
end
try
  z = complex(NaN,0)*complex(Inf,Inf);
  fprintf('P2 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P2 ERR %s\n', e.identifier);
end
try
  z = complex(0,Inf)*complex(1,0);
  fprintf('P3 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P3 ERR %s\n', e.identifier);
end
try
  z = complex(0,0)*complex(Inf,Inf);
  fprintf('P4 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P4 ERR %s\n', e.identifier);
end
try
  z = complex(0,Inf)*complex(0,1);
  fprintf('P5 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P5 ERR %s\n', e.identifier);
end
try
  z = complex(-Inf,0)*complex(0,1);
  fprintf('P6 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P6 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,0)*complex(0,1);
  fprintf('P7 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P7 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,0)*complex(0,Inf);
  fprintf('P8 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P8 ERR %s\n', e.identifier);
end
try
  z = complex(0,Inf)*complex(Inf,0);
  fprintf('P9 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P9 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,Inf)*complex(Inf,Inf);
  fprintf('P10 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P10 ERR %s\n', e.identifier);
end
try
  z = complex(0,0)*complex(0,0);
  fprintf('P11 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P11 ERR %s\n', e.identifier);
end
try
  z = complex(-Inf,0)*complex(0,Inf);
  fprintf('P12 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('P12 ERR %s\n', e.identifier);
end
try
  z = complex(NaN,NaN)*complex(1,0);
  fprintf('N1 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N1 ERR %s\n', e.identifier);
end
try
  z = complex(NaN,Inf)*complex(0,1);
  fprintf('N2 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N2 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,NaN)*complex(0,0);
  fprintf('N3 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N3 ERR %s\n', e.identifier);
end
try
  z = complex(1,Inf)*complex(0,0);
  fprintf('N4 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N4 ERR %s\n', e.identifier);
end
try
  z = complex(NaN,0)*complex(0,0);
  fprintf('N5 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N5 ERR %s\n', e.identifier);
end
try
  z = complex(0,0)*complex(NaN,NaN);
  fprintf('N6 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N6 ERR %s\n', e.identifier);
end
try
  z = complex(2,Inf)*complex(0,0);
  fprintf('N7 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N7 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,0)*complex(Inf,0);
  fprintf('N8 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('N8 ERR %s\n', e.identifier);
end
fprintf('R1 ctrl real Inf*0 re=%.17g\n', Inf*0);
fprintf('MATLAB_VERSION=%s\n', version);
