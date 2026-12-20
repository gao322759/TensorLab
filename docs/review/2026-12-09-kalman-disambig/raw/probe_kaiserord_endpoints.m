% probe_kaiserord_endpoints.m
% 目的：分离「0 端点」与「Nyquist 端点」哪个被 MATLAB 判非法。
% 全部用 2 条边（长度合法，排除 InvalidDimensionsLengthF 干扰），只暴露范围判据。
disp('=== KAISERORD ENDPOINT PROBE BEGIN ===');
disp(['MATLAB_VERSION=' version]);
cases = { ...
  'D_0_and_mid',  [0 0.5]; ...
  'E_mid_and_nyq',[0.5 1]; ...
  'F_0p2_and_nyq',[0.2 1]; ...
  'G_both_ends',  [0 1]; ...
  'H_strict_inside',[0.2 0.5] ...
};
for k = 1:size(cases,1)
    name = cases{k,1};
    f    = cases{k,2};
    disp(['--- CASE ' name ' ---']);
    disp(['  f = ' mat2str(f)]);
    try
        [n, Wn, beta, ftype] = kaiserord(f, [1 0], [0.01 0.001], 2);
        disp('  STATUS=OK');
        disp(['  n=' num2str(n) ' Wn=' mat2str(Wn,6) ' beta=' num2str(beta,8) ' ftype=' ftype]);
    catch ME
        disp('  STATUS=ERROR');
        disp(['  IDENTIFIER=' ME.identifier]);
        disp(['  MESSAGE=' ME.message]);
    end
end
disp('=== KAISERORD ENDPOINT PROBE END ===');
