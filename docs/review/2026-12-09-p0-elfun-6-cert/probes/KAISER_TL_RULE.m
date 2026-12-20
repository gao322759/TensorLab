% TL 侧对照：kaiserord 的 f/a 长度规则 + Nyquist 端点（与 ml_rule.m / ml_shape.m 同输入）
fs = 2;
r1 = kaiserord([0.2 0.3], [1 0], [0.01 0.001], fs);
fprintf('RULE|2edge+2mag|OK|n=%.17g\n', r1);
r2 = kaiserord([0 0.2 0.4 0.6], [1 0 1], [0.01 0.001 0.01], fs);
fprintf('RULE|4edge+3mag|OK|n=%.17g\n', r2);

try
    r3 = kaiserord([0 0.2 0.4 0.6], [1 0], [0.01 0.001], fs);
    fprintf('RULE|4edge+2mag_legalEdges|OK|n=%.17g\n', r3);
catch e
    fprintf('RULE|4edge+2mag_legalEdges|ERR|%s\n', e.identifier);
end

try
    r4 = kaiserord([0 0.2 0.3 1], [1 0], [0.01 0.001], fs);
    fprintf('RULE|4edge+2mag_nyq|OK|n=%.17g\n', r4);
catch e
    fprintf('RULE|4edge+2mag_nyq|ERR|%s\n', e.identifier);
end

disp('DONE');
