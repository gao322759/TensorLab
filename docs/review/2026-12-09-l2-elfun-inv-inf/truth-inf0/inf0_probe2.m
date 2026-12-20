% inf0 probe 2: exact-Inf complex trig + complex multiply rule (ML truth)
fprintf('F1 asin(complex(0,-Inf))  re=%.17g im=%.17g isreal=%d\n', real(asin(complex(0,-Inf))), imag(asin(complex(0,-Inf))), isreal(asin(complex(0,-Inf))));
fprintf('F2 atanh(complex(0,-Inf)) re=%.17g im=%.17g isreal=%d\n', real(atanh(complex(0,-Inf))), imag(atanh(complex(0,-Inf))), isreal(atanh(complex(0,-Inf))));
fprintf('F3 asin(complex(0,1e16))  re=%.17g im=%.17g\n', real(asin(complex(0,1e16))), imag(asin(complex(0,1e16))));
fprintf('F4 atanh(complex(0,1e16)) re=%.17g im=%.17g\n', real(atanh(complex(0,1e16))), imag(atanh(complex(0,1e16))));
fprintf('F5 asin(complex(Inf,Inf)) re=%.17g im=%.17g\n', real(asin(complex(Inf,Inf))), imag(asin(complex(Inf,Inf))));
fprintf('F6 atanh(complex(Inf,Inf)) re=%.17g im=%.17g\n', real(atanh(complex(Inf,Inf))), imag(atanh(complex(Inf,Inf))));
fprintf('G1 complex(0,Inf)*complex(1,1) re=%.17g im=%.17g\n', real(complex(0,Inf)*complex(1,1)), imag(complex(0,Inf)*complex(1,1)));
fprintf('G2 2*complex(0,Inf)  re=%.17g im=%.17g\n', real(2*complex(0,Inf)), imag(2*complex(0,Inf)));
fprintf('G3 complex(0,Inf)*complex(0,1) re=%.17g im=%.17g\n', real(complex(0,Inf)*complex(0,1)), imag(complex(0,Inf)*complex(0,1)));
fprintf('G4 1i*Inf  re=%.17g im=%.17g\n', real(1i*Inf), imag(1i*Inf));
fprintf('G5 (Inf*1i)*1i re=%.17g im=%.17g\n', real((Inf*1i)*1i), imag((Inf*1i)*1i));
fprintf('G6 complex(Inf,0)*complex(0,1) re=%.17g im=%.17g\n', real(complex(Inf,0)*complex(0,1)), imag(complex(Inf,0)*complex(0,1)));
MATLAB_VERSION=version;
fprintf('MATLAB_VERSION=%s\n', MATLAB_VERSION);
