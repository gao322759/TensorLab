% p9_zp2ss_familyA.m —— A 族（zp2ss）变异的**双向**证据采集（只采集，不判定）
%
% 采什么：
%   1) 每个用例 zp2ss 输出的 base 矩阵 A/B/C/D（逐元素 17 位），供 JS 侧独立复算 H 与做注入扫描；
%   2) 两个"同一传递函数、不同合法 realization"的变体：
%        SIM  = 相似变换 A'=T\(A*T), B'=T\B, C'=C*T, D'=D  （T 见下，条件数良好）
%        PERM = 状态重排（显式逐元素搬运，不用 A(perm,perm) 以免依赖索引特例）
%      两者都要与 base 逐元素不同（否则"没测到"），且 H 必须与 MATLAB 一致（否则尺子冤杀合法解）
%   3) 每个变体在 6 个频点上的 H 值
%
% 频点与判据口径（与 p8 一致）：H(s)=C*((s*I-A)\B)+D，s∈{0.7,2.3,-0.35,1.9,3.1,-2.6}，tol=1e-8
% 注入扫描（A/B/C/D/极点 各 7 档量级）在 JS 侧做：tools\analysis\ruler_mutation_v2.cjs
sv=[0.7 2.3 -0.35 1.9 3.1 -2.6];

% ================= R1  normal-1  z=[-1] p=[-2;-3] k=1
z=[-1]; p=[-2;-3]; k=1;
[A,B,C,D]=zp2ss(z,p,k);
fprintf('VAR R1 BASE n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',A(1,1),A(1,2),A(2,1),A(2,2),B(1),B(2),C(1),C(2),D);
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(2)-A)\B)+D;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
T=[2 1;0 1];
As=T\(A*T); Bs=T\B; Cs=C*T; Ds=D;
fprintf('VAR R1 SIM n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',As(1,1),As(1,2),As(2,1),As(2,2),Bs(1),Bs(2),Cs(1),Cs(2),Ds);
H=zeros(1,6);
for i=1:6
  H(i)=Cs*((sv(i)*eye(2)-As)\Bs)+Ds;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
Ap=zeros(2,2); Bp=zeros(2,1); Cp=zeros(1,2);
Ap(1,1)=A(2,2); Ap(1,2)=A(2,1); Ap(2,1)=A(1,2); Ap(2,2)=A(1,1);
Bp(1)=B(2); Bp(2)=B(1); Cp(1)=C(2); Cp(2)=C(1); Dp=D;
fprintf('VAR R1 PERM n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',Ap(1,1),Ap(1,2),Ap(2,1),Ap(2,2),Bp(1),Bp(2),Cp(1),Cp(2),Dp);
H=zeros(1,6);
for i=1:6
  H(i)=Cp*((sv(i)*eye(2)-Ap)\Bp)+Dp;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');

% ================= R2  normal-2  z=[] p=[-1;-2] k=2
z=[]; p=[-1;-2]; k=2;
[A,B,C,D]=zp2ss(z,p,k);
fprintf('VAR R2 BASE n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',A(1,1),A(1,2),A(2,1),A(2,2),B(1),B(2),C(1),C(2),D);
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(2)-A)\B)+D;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
T=[2 1;0 1];
As=T\(A*T); Bs=T\B; Cs=C*T; Ds=D;
fprintf('VAR R2 SIM n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',As(1,1),As(1,2),As(2,1),As(2,2),Bs(1),Bs(2),Cs(1),Cs(2),Ds);
H=zeros(1,6);
for i=1:6
  H(i)=Cs*((sv(i)*eye(2)-As)\Bs)+Ds;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
Ap=zeros(2,2); Bp=zeros(2,1); Cp=zeros(1,2);
Ap(1,1)=A(2,2); Ap(1,2)=A(2,1); Ap(2,1)=A(1,2); Ap(2,2)=A(1,1);
Bp(1)=B(2); Bp(2)=B(1); Cp(1)=C(2); Cp(2)=C(1); Dp=D;
fprintf('VAR R2 PERM n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',Ap(1,1),Ap(1,2),Ap(2,1),Ap(2,2),Bp(1),Bp(2),Cp(1),Cp(2),Dp);
H=zeros(1,6);
for i=1:6
  H(i)=Cp*((sv(i)*eye(2)-Ap)\Bp)+Dp;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');

% ================= R3  normal-3  z=[-1;-2] p=[-3;-4] k=1
z=[-1;-2]; p=[-3;-4]; k=1;
[A,B,C,D]=zp2ss(z,p,k);
fprintf('VAR R3 BASE n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',A(1,1),A(1,2),A(2,1),A(2,2),B(1),B(2),C(1),C(2),D);
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(2)-A)\B)+D;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
T=[2 1;0 1];
As=T\(A*T); Bs=T\B; Cs=C*T; Ds=D;
fprintf('VAR R3 SIM n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',As(1,1),As(1,2),As(2,1),As(2,2),Bs(1),Bs(2),Cs(1),Cs(2),Ds);
H=zeros(1,6);
for i=1:6
  H(i)=Cs*((sv(i)*eye(2)-As)\Bs)+Ds;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
Ap=zeros(2,2); Bp=zeros(2,1); Cp=zeros(1,2);
Ap(1,1)=A(2,2); Ap(1,2)=A(2,1); Ap(2,1)=A(1,2); Ap(2,2)=A(1,1);
Bp(1)=B(2); Bp(2)=B(1); Cp(1)=C(2); Cp(2)=C(1); Dp=D;
fprintf('VAR R3 PERM n=2|A:%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g|C:%0.17g,%0.17g|D:%0.17g|H:',Ap(1,1),Ap(1,2),Ap(2,1),Ap(2,2),Bp(1),Bp(2),Cp(1),Cp(2),Dp);
H=zeros(1,6);
for i=1:6
  H(i)=Cp*((sv(i)*eye(2)-Ap)\Bp)+Dp;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');

% ================= R5  boundary-5  z=[-1;-2;-3] p=[-4;-5;-6] k=1  (3 状态)
z=[-1;-2;-3]; p=[-4;-5;-6]; k=1;
[A,B,C,D]=zp2ss(z,p,k);
fprintf('VAR R5 BASE n=3|A:%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g,%0.17g|C:%0.17g,%0.17g,%0.17g|D:%0.17g|H:',A(1,1),A(1,2),A(1,3),A(2,1),A(2,2),A(2,3),A(3,1),A(3,2),A(3,3),B(1),B(2),B(3),C(1),C(2),C(3),D);
H=zeros(1,6);
for i=1:6
  H(i)=C*((sv(i)*eye(3)-A)\B)+D;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
T=[2 1 0;0 1 0.5;0 0 1];
As=T\(A*T); Bs=T\B; Cs=C*T; Ds=D;
fprintf('VAR R5 SIM n=3|A:%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g,%0.17g|C:%0.17g,%0.17g,%0.17g|D:%0.17g|H:',As(1,1),As(1,2),As(1,3),As(2,1),As(2,2),As(2,3),As(3,1),As(3,2),As(3,3),Bs(1),Bs(2),Bs(3),Cs(1),Cs(2),Cs(3),Ds);
H=zeros(1,6);
for i=1:6
  H(i)=Cs*((sv(i)*eye(3)-As)\Bs)+Ds;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
Ap=zeros(3,3); Bp=zeros(3,1); Cp=zeros(1,3);
Ap(1,1)=A(3,3); Ap(1,2)=A(3,2); Ap(1,3)=A(3,1);
Ap(2,1)=A(2,3); Ap(2,2)=A(2,2); Ap(2,3)=A(2,1);
Ap(3,1)=A(1,3); Ap(3,2)=A(1,2); Ap(3,3)=A(1,1);
Bp(1)=B(3); Bp(2)=B(2); Bp(3)=B(1);
Cp(1)=C(3); Cp(2)=C(2); Cp(3)=C(1); Dp=D;
fprintf('VAR R5 PERM n=3|A:%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g,%0.17g|B:%0.17g,%0.17g,%0.17g|C:%0.17g,%0.17g,%0.17g|D:%0.17g|H:',Ap(1,1),Ap(1,2),Ap(1,3),Ap(2,1),Ap(2,2),Ap(2,3),Ap(3,1),Ap(3,2),Ap(3,3),Bp(1),Bp(2),Bp(3),Cp(1),Cp(2),Cp(3),Dp);
H=zeros(1,6);
for i=1:6
  H(i)=Cp*((sv(i)*eye(3)-Ap)\Bp)+Dp;
end
for i=1:6
  fprintf('%0.17g,',H(i));
end
fprintf('\n');
