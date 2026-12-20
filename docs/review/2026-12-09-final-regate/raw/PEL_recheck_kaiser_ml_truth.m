% platform-eng-lead 独立复跑驱动（只调用 toolbox 的探针，不修改它）
% 目的：把 toolbox-lead 的「单源自采」升级为「platform 独立复核」，三流分离采集。
here = fileparts(mfilename('fullpath'));
probe = fullfile(here, '..', '..', '2026-12-09-p0-elfun-6-cert', 'probes', 'KAISER_ML_TRUTH.m');
fprintf('DRIVER|PROBE_PATH=%s\n', probe);
run(probe);
fprintf('DRIVER|END\n');
