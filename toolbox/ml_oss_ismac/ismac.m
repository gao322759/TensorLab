function tf = ismac()
%ISMAC True when running on macOS.
%   TF = ISMAC() returns logical true on macOS.
%
%   【常量桩，不反映真实平台】内核未暴露可区分 macOS 与 Linux 的宿主探测
%   API：两者 OS 环境变量形态相同、FILESEP 同为 '/'；要取真值只能走
%   SYSTEM('uname -s')，会给每次调用引入进程派生开销（K19 性能红线），
%   故本函数固定返回 false。TensorLab 当前仅支持/验证 Windows 与 Linux
%   （docs/gaps.md C4），macOS 上返回值不反映真实平台，已列入反作弊名单。

    tf = false;
end
