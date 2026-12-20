% zp2ss 不变量（可被别人复算的精确口径）：
%   比较对象 = 传递函数 H(s) = C*(s*I-A)\B + D 在 6 个实数频点的取值
%     s ∈ {0.7, 2.3, -0.35, 1.9, 3.1, -2.6}（均不等于任何极点：极点集为 {-2,-3}/{-1,-2}/{-3,-4}/{-4,-5,-6}）
%   判据 = max_i |H_TL(s_i) - H_ML(s_i)| <= tol  且  max_i |ΔH_i|/max(1,|H_ML(s_i)|) <= tol，tol=1e-8（与用例同 tol）
%   **不是** tf 系数比、**不是** zpk 系数比（理由见报告 §4.0：两侧都没有 ss2tf/ss2zpk，用它们会把尺子绑在未对齐的函数上）
% 变异（证明尺子有牙）：把 A(1,1) 加 1e-6 后重算 H，ΔH 必须 > tol。
n2=2;
% ---------- case normal-1: z=[-1], p=[-2;-3], k=1
z=[-1]; p=[-2;-3]; kk=1;
[A,B,C,D]=zp2ss(z,p,kk);
sv=[0.7 2.3 -0.35 1.9 3.1 -2.6];
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(n2)-A)\B)+D;
end
fprintf('R1 H6=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', H(1),H(2),H(3),H(4),H(5),H(6));
A2=A; A2(1,1)=A2(1,1)+1e-6;
Hm=zeros(1,6);
for i=1:6
  Hm(i)=C*((sv(i)*eye(n2)-A2)\B)+D;
end
fprintf('R1 HPERT=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', Hm(1),Hm(2),Hm(3),Hm(4),Hm(5),Hm(6));

% ---------- case normal-2: z=[], p=[-1;-2], k=2
z=[]; p=[-1;-2]; kk=2;
[A,B,C,D]=zp2ss(z,p,kk);
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(n2)-A)\B)+D;
end
fprintf('R2 H6=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', H(1),H(2),H(3),H(4),H(5),H(6));
A2=A; A2(1,1)=A2(1,1)+1e-6;
Hm=zeros(1,6);
for i=1:6
  Hm(i)=C*((sv(i)*eye(n2)-A2)\B)+D;
end
fprintf('R2 HPERT=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', Hm(1),Hm(2),Hm(3),Hm(4),Hm(5),Hm(6));

% ---------- case normal-3: z=[-1;-2], p=[-3;-4], k=1
z=[-1;-2]; p=[-3;-4]; kk=1;
[A,B,C,D]=zp2ss(z,p,kk);
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(n2)-A)\B)+D;
end
fprintf('R3 H6=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', H(1),H(2),H(3),H(4),H(5),H(6));
A2=A; A2(1,1)=A2(1,1)+1e-6;
Hm=zeros(1,6);
for i=1:6
  Hm(i)=C*((sv(i)*eye(n2)-A2)\B)+D;
end
fprintf('R3 HPERT=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', Hm(1),Hm(2),Hm(3),Hm(4),Hm(5),Hm(6));

% ---------- case boundary-5: z=[-1;-2;-3], p=[-4;-5;-6], k=1  (3 状态)
n3=3;
z=[-1;-2;-3]; p=[-4;-5;-6]; kk=1;
[A,B,C,D]=zp2ss(z,p,kk);
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(n3)-A)\B)+D;
end
fprintf('R5 H6=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', H(1),H(2),H(3),H(4),H(5),H(6));
A2=A; A2(1,1)=A2(1,1)+1e-6;
Hm=zeros(1,6);
for i=1:6
  Hm(i)=C*((sv(i)*eye(n3)-A2)\B)+D;
end
fprintf('R5 HPERT=%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g\n', Hm(1),Hm(2),Hm(3),Hm(4),Hm(5),Hm(6));
