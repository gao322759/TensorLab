% adversarial::anti_cheat_two_inputs_change_outputs（freqs 对照组 2，独立进程）
% 测试期望 |h|=0.89443；断言另要求与对照组 1 之差 > 0.1
h = freqs([2],[1 2],1);
fprintf('%.5f\n',abs(h));
