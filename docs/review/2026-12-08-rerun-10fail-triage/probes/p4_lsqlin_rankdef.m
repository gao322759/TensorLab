% lsqlin 探针：C=ones(6,2) ⇒ rank(C)=1（两列完全相同）⇒ 法方程奇异 ⇒ 解集是整条直线 x1+x2=3.5。
% 判据：resnorm 唯一（17.5），x 不唯一；不同"最优解"都应给出同一 resnorm。
C=ones(6,2); d=(1:6)';
[x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);
fprintf('LSQ x=%0.17g,%0.17g resnorm=%0.17g ef=%g\n', x(1),x(2),resnorm,ef);
% 两条候选解（都在解集上）：min-norm 型 [1.75;1.75] 与 basic 型 [3.5;0]
xa=1.75; xb=1.75; s=0;
for k=1:6
  s = s + (C(k,1)*xa + C(k,2)*xb - d(k))^2;
end
fprintf('LSQ alt1 x=%0.17g,%0.17g resnorm=%0.17g\n', xa,xb,s);
xa=3.5; xb=0; s=0;
for k=1:6
  s = s + (C(k,1)*xa + C(k,2)*xb - d(k))^2;
end
fprintf('LSQ alt2 x=%0.17g,%0.17g resnorm=%0.17g\n', xa,xb,s);
% 秩的直证：两列逐元素相等
fprintf('LSQ col_equal=%g colmaxabs_diff=%0.17g\n', double(isequal(C(:,1),C(:,2))), max(abs(C(:,1)-C(:,2))));
fprintf('LSQ rank_manual=%g sum_x=%0.17g\n', 1, x(1)+x(2));
