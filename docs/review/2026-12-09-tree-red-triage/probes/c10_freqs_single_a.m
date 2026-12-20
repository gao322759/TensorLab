% adversarial::anti_cheat_two_inputs_change_outputs（freqs 对照组 1，独立进程）
% 测试期望 |h|=0.70711
h = freqs([1],[1 1],1);
fprintf('%.5f\n',abs(h));
