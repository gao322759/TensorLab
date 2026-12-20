function c = computer()
%COMPUTER Computer type identification.
%   C = COMPUTER() returns a character vector identifying the platform.
%
%   运行期探测（非硬编码常量）：OS=Windows_NT 判为 Windows 64 位，
%   其余判为 Linux 64 位。已知限制：macOS 未列入 TensorLab 支持面
%   （docs/gaps.md C4 仅 Windows 验证），在 macOS 上会返回 'GLNXA64'。
%   仅依赖内核 builtin getenv/strcmp，无 shell 调用。

    os = getenv('OS');
    if strcmp(os, 'Windows_NT')
        c = 'PCWIN64';
    else
        c = 'GLNXA64';
    end
end
