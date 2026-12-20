% ML_imnoise_truth.m — imnoise 真值（关窗后一次跑完；未运行，等待 M 窗口）
% 出口只打 ASCII 标签；随机路径一律打结构量（size/class/min/max/changed-count），不比对具体数值
A0 = reshape(uint8(0:15), 4, 4);   % 4x4 uint8 灰度
Ad = double(A0) / 255;             % double 版（imnoise 的典型输入）

fprintf('C1 bad_type_uint8\n');
try
  J = imnoise(A0, 'bad');
  fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C2 empty_double\n');
try
  J = imnoise([], 'gaussian');
  fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C3 anchor_gaussian\n');
try
  J = imnoise(Ad, 'gaussian');
  fprintf('  NOERR class=%s size=%s min=%.17g max=%.17g\n', class(J), mat2str(size(J)), min(J(:)), max(J(:)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C4 saltpepper_D0\n');
try
  J = imnoise(Ad, 'salt & pepper', 0);
  fprintf('  NOERR class=%s size=%s changed=%d\n', class(J), mat2str(size(J)), nnz(J(:) ~= Ad(:)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C5 saltpepper_D1\n');
try
  J = imnoise(Ad, 'salt & pepper', 1);
  fprintf('  NOERR class=%s size=%s changed=%d nzero=%d none=%d\n', class(J), mat2str(size(J)), nnz(J(:) ~= Ad(:)), nnz(J(:) == 0), nnz(J(:) == 1));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C6 anchor_speckle\n');
try
  J = imnoise(Ad, 'speckle', 0.1);
  fprintf('  NOERR class=%s size=%s min=%.17g max=%.17g\n', class(J), mat2str(size(J)), min(J(:)), max(J(:)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C7 char_image\n');
try
  J = imnoise('abc', 'gaussian');
  fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C8 negative_variance\n');
try
  J = imnoise(Ad, 'gaussian', 0, -0.01);
  fprintf('  NOERR class=%s size=%s min=%.17g\n', class(J), mat2str(size(J)), min(J(:)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('C9 case_insensitive\n');
try
  J = imnoise(Ad, 'GAUSSIAN');
  fprintf('  NOERR class=%s size=%s min=%.17g max=%.17g\n', class(J), mat2str(size(J)), min(J(:)), max(J(:)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end

fprintf('DONE\n');
