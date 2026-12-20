% 定位探针：分开看 ss() 对象本身有哪些可读属性，以及 tf() 对象是否可读 Numerator。
% 目的：把 canary 报错 "Undefined property 'Numerator' for class ss" 归到具体对象与属性上。
s = ss(-1, 1, 1, 0);
fprintf('ss class: %s\n', class(s));
t = tf(1, [1 3 2]);
fprintf('tf class: %s\n', class(t));
fprintf('tf.Numerator ->\n');
disp(t.Numerator);
fprintf('tf.Denominator ->\n');
disp(t.Denominator);
fprintf('now ss.Numerator ->\n');
disp(s.Numerator);
fprintf('REACHED_END\n');
