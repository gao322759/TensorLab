% addpref 状态性探针：同一 group/key 在"新进程"里再 addpref 一次会怎样。
% 若 MATLAB 侧报 PreferenceAlreadyExists 而 TL 侧成功，即证明：MATLAB 偏好项**跨进程持久化**（落盘），
% 该用例不可重跑；而 TL 侧只在进程内保存。
g='tl_diag_addpref_2334';
addpref(g,'k',42);
v=getpref(g,'k');
fprintf('ADD v=%0.17g ispref=%g\n', v, double(ispref(g,'k')));
