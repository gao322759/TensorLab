% probe_kaiserord_demo_input.m
% 目的：判定 demos/signal_toolbox.m:50 的调用在 MATLAB R2026a 下是否报错。
% 三种输入：
%   A = demo 现行写法（4 边 band-edge，含 0 与 Nyquist 端点）
%   B = 2 边 transition-edge 写法（12-07 迁移后的约定形态）
%   C = 12-07 台账实测过的对照写法 kaiserord([0 0.4 0.5 1],...)
% 输出一律走 stdout，每行一个 KEY=VALUE，便于逐字节采集。

disp('=== KAISERORD PROBE BEGIN ===');
disp(['MATLAB_VERSION=' version]);

cases = { ...
  'A_demo_4edge_0_to_nyq',   [0 0.2 0.3 1],        [1 0], [0.01 0.001], 2; ...
  'B_2edge_transition',      [0.2 0.3],            [1 0], [0.01 0.001], 2; ...
  'C_4edge_0p4_0p5',         [0 0.4 0.5 1],        [1 0], [0.01 0.001], 2  ...
};

for k = 1:size(cases, 1)
    name = cases{k, 1};
    f    = cases{k, 2};
    a    = cases{k, 3};
    dev  = cases{k, 4};
    fs   = cases{k, 5};
    disp(['--- CASE ' name ' ---']);
    disp(['  f   = ' mat2str(f)]);
    disp(['  a   = ' mat2str(a)]);
    disp(['  dev = ' mat2str(dev)]);
    disp(['  fs  = ' mat2str(fs)]);
    try
        [n, Wn, beta, ftype] = kaiserord(f, a, dev, fs);
        disp('  STATUS=OK');
        disp(['  n=' num2str(n)]);
        disp(['  Wn=' mat2str(Wn, 6)]);
        disp(['  beta=' num2str(beta, 8)]);
        disp(['  ftype=' ftype]);
    catch ME
        disp('  STATUS=ERROR');
        disp(['  IDENTIFIER=' ME.identifier]);
        disp(['  MESSAGE=' ME.message]);
    end
end

disp('=== KAISERORD PROBE END ===');
