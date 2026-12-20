% 判定上一轮 TL 探针输出不一致是否来自"工具箱挂载未生效 → 落到内建实现"。
fprintf('EXIST_ACSCD=%s\n', exist('acscd', 'file'));
fprintf('WHICH_ACSCD=%s\n', which('acscd'));
fprintf('WHICH_ATAN2D=%s\n', which('atan2d'));
w = warning('off', 'all');
v = acscd(0);
fprintf('ACSCD0_RE=%s IM=%s\n', mat2str(real(v), 17), mat2str(imag(v), 17));
try
    t = atan2d(1);
    fprintf('ATAN2D1_NO_ERROR RE=%s\n', mat2str(real(t), 17));
catch err
    fprintf('ATAN2D1_ERR id=%s\n', err.identifier);
end
%#ok<*NASGU>
