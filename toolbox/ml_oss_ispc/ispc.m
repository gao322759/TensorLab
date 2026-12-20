function tf = ispc()
%ISPC True when running on Windows.
%   TF = ISPC() returns logical true on Windows platforms and false on
%   Linux/macOS.
%
%   运行期探测（非硬编码常量）：Windows 进程环境变量 OS 恒为
%   'Windows_NT'；Linux/macOS 未设置该变量，GETENV 返回 1x0 char，
%   STRCMP 判假。仅依赖内核 builtin getenv/strcmp/isempty，无 shell 调用。

    os = getenv('OS');
    tf = ~isempty(os) && strcmp(os, 'Windows_NT');
end
