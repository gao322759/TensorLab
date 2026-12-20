% which path produces NaN: times vs mtimes, and 0-component behaviour
fprintf('D1 Inf .* 1i        re=%.17g im=%.17g\n', real(Inf .* 1i), imag(Inf .* 1i));
fprintf('D2 Inf * 1i         re=%.17g im=%.17g\n', real(Inf * 1i), imag(Inf * 1i));
fprintf('D3 times(Inf,1i)    re=%.17g im=%.17g\n', real(times(Inf,1i)), imag(times(Inf,1i)));
fprintf('D4 mtimes(Inf,1i)   re=%.17g im=%.17g\n', real(mtimes(Inf,1i)), imag(mtimes(Inf,1i)));
fprintf('D5 complex(0,Inf)*complex(0,1) re=%.17g im=%.17g\n', real(complex(0,Inf)*complex(0,1)), imag(complex(0,Inf)*complex(0,1)));
fprintf('D6 complex(0,Inf)*complex(1,1) re=%.17g im=%.17g\n', real(complex(0,Inf)*complex(1,1)), imag(complex(0,Inf)*complex(1,1)));
fprintf('D7 Inf*complex(0,1) re=%.17g im=%.17g\n', real(Inf*complex(0,1)), imag(Inf*complex(0,1)));
fprintf('D8 2*complex(0,Inf) re=%.17g im=%.17g\n', real(2*complex(0,Inf)), imag(2*complex(0,Inf)));
fprintf('D9 Inf+complex(0,Inf) re=%.17g im=%.17g\n', real(Inf+complex(0,Inf)), imag(Inf+complex(0,Inf)));
fprintf('E1 asin(complex(0,1e16)) re=%.17g im=%.17g\n', real(asin(complex(0,1e16))), imag(asin(complex(0,1e16))));
fprintf('E2 atanh(complex(0,1e16)) re=%.17g im=%.17g\n', real(atanh(complex(0,1e16))), imag(atanh(complex(0,1e16))));
fprintf('E3 asin(complex(1e-16,1e16)) re=%.17g im=%.17g\n', real(asin(complex(1e-16,1e16))), imag(asin(complex(1e-16,1e16))));
