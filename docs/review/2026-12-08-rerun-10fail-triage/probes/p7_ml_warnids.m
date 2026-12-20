% 只用 ASCII 输出：把 MATLAB 自己的 warning identifier 打出来（中文消息会因控制台编码变成乱码，但 identifier 永远是 ASCII）。
X=[1 0;1 1;1 2;1 3;1 4;1 5];
lastwarn('');
y=[1 2 1 3 2 4]';
[b,dev]=glmfit(X,y,'normal');
[m,id]=lastwarn;
fprintf('ID_GLM_NORMAL=%s\n', id);

lastwarn('');
y=[0 0 1 1 1 1]';
[b,dev]=glmfit(X,y,'binomial');
[m,id]=lastwarn;
fprintf('ID_GLM_BINOM_SEP=%s\n', id);

lastwarn('');
C=ones(6,2); d=(1:6)';
[x,rn]=lsqlin(C,d,[],[],[],[],[],[],[],[]);
[m,id]=lastwarn;
fprintf('ID_LSQLIN_RANK=%s\n', id);
