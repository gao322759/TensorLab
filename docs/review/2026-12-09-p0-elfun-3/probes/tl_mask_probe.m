z = 1 + 2i;
mk = true;
z(mk) = 0;
disp(['k01|scalar-complex-assign-true|' mat2str(real(z), 17)]);

w = [1+1i 2+2i];
mask = [true false];
w(mask) = 0;
disp(['k02|array-complex-assign-mixed|' mat2str(real(w), 17)]);
disp(['k03|array-complex-imag|' mat2str(imag(w), 17)]);

q = 3 + 4i;
m0 = false;
if any(any(m0))
  q(m0) = 0;
end
disp(['k04|guarded-empty-skip|' mat2str(real(q), 17)]);

r = [NaN+NaN*1i 5+6i];
mr = (abs(real(r)) == Inf);
disp(['k05|mask-on-array|' mat2str(mr, 17)]);
if any(any(mr))
  r(mr) = 0;
end
disp(['k06|guarded-array-assign|' mat2str(real(r), 17)]);

x = 1000 + 1i;
cx = cosh(x);
disp(['k07|cosh-inf|' mat2str(real(cx), 17)]);
ov = (abs(real(cx)) == Inf);
disp(['k08|ov-scalar|' mat2str(ov, 17)]);
if any(any(ov))
  yy = 1 ./ cx;
  yy(ov) = 0;
  disp(['k09|guarded-scalar-assign|' mat2str(real(yy), 17)]);
end
disp('DONE');
