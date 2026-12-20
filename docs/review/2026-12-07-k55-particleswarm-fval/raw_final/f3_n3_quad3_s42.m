addpath('F:/软件开发/TensorLab/toolbox/optim_batch');
rng(42);
fun = @tl_testobj_quad3;
fs = @(v) sum((v-[1;2;3]).^2);
[x, fval] = particleswarm(fun, 3);
fprintf('PROBE f3_n3_quad3_s42 obj=tl_testobj_quad3 nvars=3 seed=42\n');
nx = numel(x);
fprintf('NUMEL_X=%d\n', nx);
for i = 1:nx
    fprintf('X[%d]=%.17g\n', i, x(i));
end
fprintf('FVAL=%.17g\n', fval);
fx = fun(x);
fprintf('FUN_X=%.17g\n', fx);
fprintf('D_FVAL_MINUS_FUNX=%.17g\n', fval - fx);
for i = 1:nx
    vv = fs(x(i));
    fprintf('CAND_SINGLE[%d]=%.17g D=%.17g\n', i, vv, fval - vv);
end
sx = 0;
for i = 1:nx
    sx = sx + x(i);
end
fprintf('SUM_X=%.17g\n', sx);
rng(42);
np = 12; maxit = 50; w = 0.72; c1 = 1.49; c2 = 1.49;
nv = 3;
lo = -10*ones(nv,1); hi = 10*ones(nv,1);
pos = zeros(np,nv); vel = zeros(np,nv);
for i = 1:np
    for j = 1:nv
        pos(i,j) = lo(j) + (hi(j)-lo(j))*rand;
        vel(i,j) = 0.1*(hi(j)-lo(j))*randn;
    end
end
fit = zeros(np,1);
for i = 1:np
    fit(i) = fun(pos(i,:)');
end
pbest = pos; pbestf = fit;
[gbestf, gi] = min(fit);
gbest = pos(gi,:);
for it = 1:maxit
    for i = 1:np
        for j = 1:nv
            r1 = rand; r2 = rand;
            vel(i,j) = w*vel(i,j) + c1*r1*(pbest(i,j)-pos(i,j)) + c2*r2*(gbest(j)-pos(i,j));
            v = pos(i,j) + vel(i,j);
            if v < lo(j), v = lo(j); end
            if v > hi(j), v = hi(j); end
            pos(i,j) = v;
        end
        f = fun(pos(i,:)');
        fit(i) = f;
        if f < pbestf(i)
            pbestf(i) = f;
            pbest(i,:) = pos(i,:);
            if f < gbestf
                gbestf = f;
                gbest = pos(i,:);
            end
        end
    end
end
xr = gbest';
fprintf('REPL_NUMEL_X=%d\n', numel(xr));
for i = 1:numel(xr)
    fprintf('REPL_X[%d]=%.17g\n', i, xr(i));
end
fprintf('REPL_GBESTF=%.17g\n', gbestf);
fprintf('REPL_FUN_XR=%.17g\n', fun(xr));
fprintf('D_FVAL_MINUS_REPLGBESTF=%.17g\n', fval - gbestf);
fprintf('D_X1_MINUS_REPLX1=%.17g\n', x(1) - xr(1));
fprintf('REPL_PBESTF1=%.17g D_FVAL_MINUS_PBESTF1=%.17g\n', pbestf(1), fval - pbestf(1));
fprintf('REPL_FIT1=%.17g D_FVAL_MINUS_FIT1=%.17g\n', fit(1), fval - fit(1));
sf = 0; mfit = fit(1); mpb = pbestf(1);
for i = 1:np
    sf = sf + fit(i);
    if fit(i) < mfit, mfit = fit(i); end
    if pbestf(i) > mpb, mpb = pbestf(i); end
end
fprintf('REPL_MEANFIT=%.17g D=%.17g\n', sf/np, fval - sf/np);
fprintf('REPL_MINFIT=%.17g D=%.17g\n', mfit, fval - mfit);
fprintf('REPL_MAXPBESTF=%.17g D=%.17g\n', mpb, fval - mpb);
fprintf('__PROBE_END__\n');
