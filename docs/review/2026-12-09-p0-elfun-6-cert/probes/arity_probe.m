% 只读取证：nthroot 的 arity 面（缺参 / 多参）在两侧的行为（不用 eval，逐条显式）
try
    a = nthroot(8);
    fprintf('C1|nthroot(8)|OK|RE=%s\n', mat2str(real(a), 17));
catch e
    fprintf('C1|nthroot(8)|ERR|%s\n', e.identifier);
end
try
    b = nthroot([8 27], 3);
    fprintf('C2|nthroot([8 27],3)|OK|RE=%s\n', mat2str(real(b), 17));
catch e
    fprintf('C2|nthroot([8 27],3)|ERR|%s\n', e.identifier);
end
try
    c = nthroot(8, 3, 1);
    fprintf('C3|nthroot(8,3,1)|OK|RE=%s\n', mat2str(real(c), 17));
catch e
    fprintf('C3|nthroot(8,3,1)|ERR|%s\n', e.identifier);
end
try
    d = nthroot([8 27]);
    fprintf('C4|nthroot([8 27])|OK|RE=%s\n', mat2str(real(d), 17));
catch e
    fprintf('C4|nthroot([8 27])|ERR|%s\n', e.identifier);
end
disp('DONE');
