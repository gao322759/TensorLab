% addpref 持久化读取探针（不写，只读）：如果上一轮 addpref 的结果真的落盘，这里能读到。
g='tl_diag_addpref_2334';
fprintf('PEEK ispref=%g\n', double(ispref(g,'k')));
