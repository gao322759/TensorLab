% 确认 f/a 长度规则：numel(a) = numel(f)/2 + 1 ?
fs = 2;
probe = { ...
  {[0.2 0.3], [1 0], [0.01 0.001]}, ...
  {[0 0.2 0.4 0.6], [1 0 1], [0.01 0.001 0.01]}, ...
  {[0 0.2 0.4 0.6], [1 0], [0.01 0.001]}, ...
};
labels = {'2edge+2mag', '4edge+3mag', '4edge+2mag'};
for k = 1:numel(probe)
    f = probe{k}{1}; a = probe{k}{2}; dev = probe{k}{3};
    try
        [n, Wn, beta, ftype] = kaiserord(f, a, dev, fs);
        fprintf('RULE|%s|OK|n=%.17g|wn=%s|beta=%.17g|ftype=%s\n', labels{k}, n, mat2str(Wn, 17), beta, ftype);
    catch e
        fprintf('RULE|%s|ERR|%s\n', labels{k}, e.identifier);
    end
end
disp('DONE');
