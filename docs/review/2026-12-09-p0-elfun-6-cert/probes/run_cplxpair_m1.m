addpath('F:\软件开发\TensorLab\.tmp\elfun6_mut\cplxpair_m1');
disp(which('cplxpair'));
% 6 函数判别力认证：逐用例执行，输出 <fn>|<slot>|OK|RE=..|IM=.. 或 <fn>|<slot>|ERR|<identifier>
% 与 ml 侧完全同一 body；mat2str 一律拆 real/imag（规避复数整体只打 5 位的坑）
try
    y = cot([0.5 12]);
    fprintf('cot|n1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cot|n1|ERR|%s\n', e.identifier);
end
try
    y = cot([pi/4 pi/3]);
    fprintf('cot|n2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cot|n2|ERR|%s\n', e.identifier);
end
try
    y = cot([1+1i 2]);
    fprintf('cot|n3|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cot|n3|ERR|%s\n', e.identifier);
end
try
    y = cot([pi/2 pi/4]);
    fprintf('cot|b1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cot|b1|ERR|%s\n', e.identifier);
end
try
    y = cot([1e-8 1-1e-8]);
    fprintf('cot|b2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cot|b2|ERR|%s\n', e.identifier);
end
try
    y = cot('x');
    fprintf('cot|a1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cot|a1|ERR|%s\n', e.identifier);
end
try
    y = cot(int8(1));
    fprintf('cot|a2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cot|a2|ERR|%s\n', e.identifier);
end
try
    y = csc([0.5 1 2]);
    fprintf('csc|n1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csc|n1|ERR|%s\n', e.identifier);
end
try
    y = csc([pi/6 pi/2]);
    fprintf('csc|n2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csc|n2|ERR|%s\n', e.identifier);
end
try
    y = csc([1+1i 2]);
    fprintf('csc|n3|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csc|n3|ERR|%s\n', e.identifier);
end
try
    y = csc([1e-8 pi-1e-8]);
    fprintf('csc|b1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csc|b1|ERR|%s\n', e.identifier);
end
try
    y = csc([pi/2 1]);
    fprintf('csc|b2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csc|b2|ERR|%s\n', e.identifier);
end
try
    y = csc('x');
    fprintf('csc|a1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csc|a1|ERR|%s\n', e.identifier);
end
try
    y = csc(int8(1));
    fprintf('csc|a2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csc|a2|ERR|%s\n', e.identifier);
end
try
    y = csch([0.5 1 2]);
    fprintf('csch|n1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csch|n1|ERR|%s\n', e.identifier);
end
try
    y = csch([1 -1]);
    fprintf('csch|n2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csch|n2|ERR|%s\n', e.identifier);
end
try
    y = csch([1+1i 2]);
    fprintf('csch|n3|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csch|n3|ERR|%s\n', e.identifier);
end
try
    y = csch([1e-8 1+1e-8]);
    fprintf('csch|b1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csch|b1|ERR|%s\n', e.identifier);
end
try
    y = csch([20 30]);
    fprintf('csch|b2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csch|b2|ERR|%s\n', e.identifier);
end
try
    y = csch('x');
    fprintf('csch|a1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csch|a1|ERR|%s\n', e.identifier);
end
try
    y = csch(int8(1));
    fprintf('csch|a2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('csch|a2|ERR|%s\n', e.identifier);
end
try
    y = nthroot([8 27],3);
    fprintf('nthroot|n1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('nthroot|n1|ERR|%s\n', e.identifier);
end
try
    y = nthroot([32 -32],5);
    fprintf('nthroot|n2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('nthroot|n2|ERR|%s\n', e.identifier);
end
try
    y = nthroot([64 729],6);
    fprintf('nthroot|n3|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('nthroot|n3|ERR|%s\n', e.identifier);
end
try
    y = nthroot([2 -2],3);
    fprintf('nthroot|b1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('nthroot|b1|ERR|%s\n', e.identifier);
end
try
    y = nthroot([1024 59049],5);
    fprintf('nthroot|b2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('nthroot|b2|ERR|%s\n', e.identifier);
end
try
    y = nthroot([-4 4],2);
    fprintf('nthroot|a1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('nthroot|a1|ERR|%s\n', e.identifier);
end
try
    y = nthroot(8);
    fprintf('nthroot|a2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('nthroot|a2|ERR|%s\n', e.identifier);
end
try
    y = sec([0 1 2]);
    fprintf('sec|n1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('sec|n1|ERR|%s\n', e.identifier);
end
try
    y = sec([pi/3 pi/6]);
    fprintf('sec|n2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('sec|n2|ERR|%s\n', e.identifier);
end
try
    y = sec([1+1i 2]);
    fprintf('sec|n3|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('sec|n3|ERR|%s\n', e.identifier);
end
try
    y = sec([0 1e-300]);
    fprintf('sec|b1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('sec|b1|ERR|%s\n', e.identifier);
end
try
    y = sec([pi/2 1]);
    fprintf('sec|b2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('sec|b2|ERR|%s\n', e.identifier);
end
try
    y = sec('x');
    fprintf('sec|a1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('sec|a1|ERR|%s\n', e.identifier);
end
try
    y = sec(int8(1));
    fprintf('sec|a2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('sec|a2|ERR|%s\n', e.identifier);
end
try
    y = cplxpair([1+1i 1-1i 2]);
    fprintf('cplxpair|n1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cplxpair|n1|ERR|%s\n', e.identifier);
end
try
    y = cplxpair([3 1+1i 1-1i]);
    fprintf('cplxpair|n2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cplxpair|n2|ERR|%s\n', e.identifier);
end
try
    y = cplxpair([0.5 1+1i 1-1i]);
    fprintf('cplxpair|n3|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cplxpair|n3|ERR|%s\n', e.identifier);
end
try
    y = cplxpair([3+1i 3-1i 1+1i 1-1i]);
    fprintf('cplxpair|b1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cplxpair|b1|ERR|%s\n', e.identifier);
end
try
    y = cplxpair([1+1i 1-1i]);
    fprintf('cplxpair|b2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cplxpair|b2|ERR|%s\n', e.identifier);
end
try
    y = cplxpair([2+2i 1+1i]);
    fprintf('cplxpair|a1|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cplxpair|a1|ERR|%s\n', e.identifier);
end
try
    y = cplxpair('x');
    fprintf('cplxpair|a2|OK|RE=%s|IM=%s\n', mat2str(real(y), 17), mat2str(imag(y), 17));
catch e
    fprintf('cplxpair|a2|ERR|%s\n', e.identifier);
end
disp('DONE');
