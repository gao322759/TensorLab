% adversarial::fmincon_rejects_scalar_and_handles_infeasible_constraints（第一段断言）
% 不可行约束：x1 <= -1 且 -x1 <= 0。测试期望 x1=-0.5（容差 1e-2）、x2=0、exitflag=-2。
[x,f,e] = fmincon(@(v) v(1)^2,[0;0],[1 0;-1 0],[-1;0],[],[],[],[]);
fprintf('infeas %.4f %.4f %d\n',x(1),x(2),e);
