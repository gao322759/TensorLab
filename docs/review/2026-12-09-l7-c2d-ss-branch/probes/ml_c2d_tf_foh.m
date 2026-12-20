% tf 输入 'foh' 真值 + 离散输入的 MATLAB 原文错误（修正 mat2str 用法：tf 的 Numerator 是 cell）。
format long g
Ts = 0.1;

G1 = c2d(tf(1,[1 2 1]), Ts, 'foh');
fprintf('TF1_FOH num=%s den=%s Ts=%g\n', mat2str(G1.Numerator{1},12), mat2str(G1.Denominator{1},12), G1.Ts);
G2 = c2d(tf([1 0],[1 3 2]), Ts, 'foh');
fprintf('TF2_FOH num=%s den=%s Ts=%g\n', mat2str(G2.Numerator{1},12), mat2str(G2.Denominator{1},12), G2.Ts);
G3 = c2d(tf(1,[1 2 1]), Ts, 'zoh');
fprintf('TF1_ZOH num=%s den=%s\n', mat2str(G3.Numerator{1},12), mat2str(G3.Denominator{1},12));
G4 = c2d(tf(1,[1 2 1]), Ts, 'tustin');
fprintf('TF1_TUSTIN num=%s den=%s\n', mat2str(G4.Numerator{1},12), mat2str(G4.Denominator{1},12));

try
    bad = c2d(c2d(ss(-1,1,1,0), 0.1), 0.1);
    fprintf('ILL_DISCRETE_INPUT NO_ERROR sizeA=%s\n', mat2str(size(bad.A)));
catch err
    fprintf('ILL_DISCRETE_INPUT ERROR %s\n', err.message);
end
try
    bad = c2d(c2d(tf(1,[1 1]), 0.1), 0.1);
    fprintf('ILL_DISCRETE_TF NO_ERROR\n');
catch err
    fprintf('ILL_DISCRETE_TF ERROR %s\n', err.message);
end
