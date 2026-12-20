function f = filesep()
%FILESEP File separator for the current platform.
%   F = FILESEP() returns the character used to separate path components.
%
%   运行期探测（非硬编码常量）：与 ISPC/ISUNIX 同口径，用内核 builtin
%   getenv 读 OS 环境变量（Windows 恒为 'Windows_NT'，Linux/macOS 未设置
%   → 1x0 char），Windows 返回 '\'，其余返回 '/'。无 shell 调用、无新依赖。

    os = getenv('OS');
    if strcmp(os, 'Windows_NT')
        f = '\';
    else
        f = '/';
    end
end
