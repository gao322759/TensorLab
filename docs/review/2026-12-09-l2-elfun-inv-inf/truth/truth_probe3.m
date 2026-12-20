% truth probe v3 : the two cells that change when zero_small is dropped
fprintf('N1  asin(1e-16)   re=%.17g im=%.17g\n', real(asin(1e-16)), imag(asin(1e-16)));
fprintf('N2  asin(-1e-16)  re=%.17g im=%.17g\n', real(asin(-1e-16)), imag(asin(-1e-16)));
fprintf('N3  atanh(1e-16)  re=%.17g im=%.17g\n', real(atanh(1e-16)), imag(atanh(1e-16)));
fprintf('N4  atanh(-1e-16) re=%.17g im=%.17g\n', real(atanh(-1e-16)), imag(atanh(-1e-16)));
fprintf('N5  asin(1e-13)   re=%.17g im=%.17g\n', real(asin(1e-13)), imag(asin(1e-13)));
fprintf('N6  asin(1e-10)   re=%.17g im=%.17g\n', real(asin(1e-10)), imag(asin(1e-10)));
fprintf('N7  ctrl isreal(asin(NaN)) re=%d\n', isreal(asin(NaN)));
fprintf('N8  ctrl class(asin(NaN))  re=%d\n', strcmp(class(asin(NaN)), 'double'));
