% adversarial::signal_degenerate_and_anti_cheat_cases（freqs 段）
% 测试期望：|h1(1)|=1（w=0）、|h1(2)|=0.70711（w=1）、|h2|=0.89443（分母 1 2，s=j）
% 解析：|1/(1+j)|=0.7071068；|2/(2+j)|=2/sqrt(5)=0.8944272
h1 = freqs([1],[1 1],[0 1]);
h2 = freqs([2],[1 2],1);
fprintf('%.5f %.5f %.5f\n',abs(h1(1)),abs(h1(2)),abs(h2));
