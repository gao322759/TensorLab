function tf = isunix()
%ISUNIX True when running on a UNIX-like platform.
%   TF = ISUNIX() returns logical true on Linux/macOS and false on Windows.
%
%   运行期探测（非硬编码常量）：与 ISPC 同一 OS 环境变量口径，
%   非 'Windows_NT'（含未设置 → 1x0 char）即视为 UNIX-like。
%   仅依赖内核 builtin getenv/strcmp，无 shell 调用。

    os = getenv('OS');
    tf = ~strcmp(os, 'Windows_NT');
end
