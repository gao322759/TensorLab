% adversarial::c2d_d2c_d2d_degenerate_cases（第三段：d2c / d2d 往返）
% 测试期望 d2c den=[1,2,1]（1e-4）、d2d den=[1,-0.81818]（1e-4）。
G = tf(1,[1 2 1]);
Gz = c2d(G,0.1,'tustin');
Gc = d2c(Gz,0.1);
Gz2 = c2d(tf(1,[1 1]),0.1,'tustin');
G2 = d2d(Gz2,0.1,0.2,'tustin');
fprintf('d2c %.6f %.6f %.6f d2d %.6f %.6f\n', ...
    Gc.Denominator(1),Gc.Denominator(2),Gc.Denominator(3), ...
    G2.Denominator(1),G2.Denominator(2));
