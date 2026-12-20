% fold-boundary probe (TL anchor): which forms reach the 4-product formula vs a real-scalar path
% Each line is independent; label = probe id. Predictions differ only on NaN/Inf edges.
try
  z = complex(Inf,0)*complex(Inf,1);
  fprintf('F1 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F1 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,1)*complex(Inf,0);
  fprintf('F2 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F2 ERR %s\n', e.identifier);
end
try
  z = complex(NaN,0)*complex(2,0);
  fprintf('F3 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F3 ERR %s\n', e.identifier);
end
try
  z = complex(2,0)*complex(NaN,0);
  fprintf('F4 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F4 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,0)*complex(0,0);
  fprintf('F5 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F5 ERR %s\n', e.identifier);
end
try
  z = complex(0,0)*complex(Inf,0);
  fprintf('F6 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F6 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,0)*complex(2,0);
  fprintf('F7 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F7 ERR %s\n', e.identifier);
end
try
  z = complex(1,0)*complex(2,0);
  fprintf('F8 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F8 ERR %s\n', e.identifier);
end
try
  z = complex(3,4)*complex(Inf,0);
  fprintf('F9 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F9 ERR %s\n', e.identifier);
end
try
  z = complex(Inf,Inf)*complex(Inf,0);
  fprintf('F10 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F10 ERR %s\n', e.identifier);
end
try
  z = complex(0,1)*complex(Inf,0);
  fprintf('F11 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F11 ERR %s\n', e.identifier);
end
try
  z = complex(2,Inf)*complex(2,0);
  fprintf('F12 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F12 ERR %s\n', e.identifier);
end
try
  z = complex(3,0)*complex(4,0);
  fprintf('F13 re=%.17g im=%.17g\n', real(z), imag(z));
catch e
  fprintf('F13 ERR %s\n', e.identifier);
end
try
  fprintf('T1 isreal(complex(1,0))=%d\n', isreal(complex(1,0)));
catch e
  fprintf('T1 ERR %s\n', e.identifier);
end
try
  fprintf('T2 isreal(complex(Inf,0))=%d\n', isreal(complex(Inf,0)));
catch e
  fprintf('T2 ERR %s\n', e.identifier);
end
try
  fprintf('T3 isreal(complex(NaN,0))=%d\n', isreal(complex(NaN,0)));
catch e
  fprintf('T3 ERR %s\n', e.identifier);
end
try
  fprintf('T4 class(complex(Inf,0))=%s\n', class(complex(Inf,0)));
catch e
  fprintf('T4 ERR %s\n', e.identifier);
end
try
  fprintf('T5 class(complex(Inf,1))=%s\n', class(complex(Inf,1)));
catch e
  fprintf('T5 ERR %s\n', e.identifier);
end
fprintf('MATLAB_VERSION=%s\n', version);
