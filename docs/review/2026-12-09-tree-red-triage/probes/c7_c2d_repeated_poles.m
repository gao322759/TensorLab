% adversarial::c2d_d2c_d2d_degenerate_cases（第一段断言：重复极点走 Tustin 回退）
% 测试期望 den = [1, -1.80952, 0.818594]（容差 1e-4）。
% 解析核对：G=1/(s+1)^2，tustin s=2(z-1)/(0.1(z+1))=20(z-1)/(z+1)
%   ⇒ den ∝ (21z-19)^2 = 441z^2 - 798z + 361 ⇒ 归一化 [1, -1.8095238, 0.8185941]
G = tf(1,[1 2 1]);
Gz = c2d(G,0.1,'zoh');
fprintf('%.6f %.6f %.6f\n',Gz.Denominator(1),Gz.Denominator(2),Gz.Denominator(3));
