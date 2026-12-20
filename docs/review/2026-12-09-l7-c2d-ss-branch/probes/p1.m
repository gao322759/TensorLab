G = tf(1, [1 1]);
fprintf('TF class=%s\n', class(G));
fprintf('TF_Ts=%g\n', G.Ts);
fprintf('TF_isdt=%d\n', isdt(G));
