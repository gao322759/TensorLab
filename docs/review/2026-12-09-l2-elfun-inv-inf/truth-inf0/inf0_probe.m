% inf0 probe (R2026a): Inf/NaN participating in complex construction & multiply
% every complex value is split into real()/imag(); no bare %.17g on complex
fprintf('A1 Inf*1i         re=%.17g im=%.17g isreal=%d classd=%d\n', real(Inf*1i), imag(Inf*1i), isreal(Inf*1i), strcmp(class(Inf*1i),'double'));
fprintf('A2 -Inf*1i        re=%.17g im=%.17g isreal=%d classd=%d\n', real(-Inf*1i), imag(-Inf*1i), isreal(-Inf*1i), strcmp(class(-Inf*1i),'double'));
fprintf('A3 Inf*0          re=%.17g im=%.17g isreal=%d\n', real(Inf*0), imag(Inf*0), isreal(Inf*0));
fprintf('A4 Inf+Inf*1i     re=%.17g im=%.17g isreal=%d classd=%d\n', real(Inf+Inf*1i), imag(Inf+Inf*1i), isreal(Inf+Inf*1i), strcmp(class(Inf+Inf*1i),'double'));
fprintf('A5 (Inf*1i)*1i    re=%.17g im=%.17g isreal=%d classd=%d\n', real((Inf*1i)*1i), imag((Inf*1i)*1i), isreal((Inf*1i)*1i), strcmp(class((Inf*1i)*1i),'double'));
fprintf('A6 NaN*1i         re=%.17g im=%.17g isreal=%d classd=%d\n', real(NaN*1i), imag(NaN*1i), isreal(NaN*1i), strcmp(class(NaN*1i),'double'));
fprintf('A7 complex(0,Inf) re=%.17g im=%.17g isreal=%d\n', real(complex(0,Inf)), imag(complex(0,Inf)), isreal(complex(0,Inf)));
fprintf('B1 asin(Inf*1i)   re=%.17g im=%.17g isreal=%d classd=%d\n', real(asin(Inf*1i)), imag(asin(Inf*1i)), isreal(asin(Inf*1i)), strcmp(class(asin(Inf*1i)),'double'));
fprintf('B2 atanh(Inf*1i)  re=%.17g im=%.17g isreal=%d classd=%d\n', real(atanh(Inf*1i)), imag(atanh(Inf*1i)), isreal(atanh(Inf*1i)), strcmp(class(atanh(Inf*1i)),'double'));
fprintf('B3 asin(complex(0,Inf))  re=%.17g im=%.17g isreal=%d\n', real(asin(complex(0,Inf))), imag(asin(complex(0,Inf))), isreal(asin(complex(0,Inf))));
fprintf('B4 atanh(complex(0,Inf)) re=%.17g im=%.17g isreal=%d\n', real(atanh(complex(0,Inf))), imag(atanh(complex(0,Inf))), isreal(atanh(complex(0,Inf))));
fprintf('C1 ctrl 1/(-0)    re=%.17g\n', 1/(-0));
fprintf('C2 ctrl 1/(0)     re=%.17g\n', 1/(0));
fprintf('C3 ctrl Inf+0     re=%.17g\n', Inf+0);
fprintf('C4 ctrl Inf-Inf   re=%.17g\n', Inf-Inf);
fprintf('C5 ctrl 0*Inf     re=%.17g\n', 0*Inf);
fprintf('MATLAB_VERSION=%s\n', version);
