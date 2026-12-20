% K13/control canary case 1 —— 与 crates\tl-kernel\tests\k13_toolbox_control_canary.rs 的
% k13_control_dir_tf2ss_returns_canonical_companion_form 逐语句对应（仅去掉 Rust 断言）。
G = [1];
den = [1 3 2];
[A, B, C, D] = tf2ss(G, den);
fprintf('%.10g\n', A(1, 1));
fprintf('%.10g\n', A(1, 2));
fprintf('%.10g\n', A(2, 1));
fprintf('%.10g\n', A(2, 2));
fprintf('%.10g\n', B(1));
fprintf('%.10g\n', B(2));
fprintf('%.10g\n', C(1));
fprintf('%.10g\n', C(2));
fprintf('%.10g\n', D);
