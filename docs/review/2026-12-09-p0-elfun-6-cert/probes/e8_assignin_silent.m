% 最小复现：静态引用一个只由 assignin 产生的变量
disp('BEFORE-STATIC-READ');
z = y;
disp('AFTER-STATIC-READ');
