% ML_dotchar.m — MATLAB R2026a 真值采集：char 参与 dot 的隐式数值转换
% 只用 ASCII 输出标签；中文字符一律用 char([码点]) 构造，避免脚本编码干扰
fprintf('CASE|A1|dot(a,b)\n');
try, v = dot('a','b'); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A2|dot(ab,cd)\n');
try, v = dot('ab','cd'); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A3|dot(abc,def)\n');
try, v = dot('abc','def'); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A4|dot(a b,c d) space\n');
try, v = dot('a b','c d'); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A5|dot(cjk2,cjk2)\n');
try, s1 = char([20013 25991]); s2 = char([23383 31526]); fprintf('INPUT|codes=%s|%s\n', mat2str(double(s1)), mat2str(double(s2))); v = dot(s1,s2); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A6|dot(abc,[1 2 3]) char x double\n');
try, v = dot('abc',[1 2 3]); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A7|dot(abc,def,1) with dim\n');
try, v = dot('abc','def',1); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A8|dot(a,bc) length mismatch\n');
try, v = dot('a','bc'); fprintf('OK|%.17g|class=%s\n', v, class(v)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A9|dot(,,) empty\n');
try, v = dot('',''); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A10|dot(single char + numeric scalar)\n');
try, v = dot('a',98); fprintf('OK|%.17g|class=%s|size=%dx%d\n', v, class(v), size(v,1), size(v,2)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A11|dot(b,c,2) digits via char\n');
try, v = dot(char([49 50 51]), char([52 53 54])); fprintf('OK|%.17g|class=%s\n', v, class(v)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A12|cross(a,b) size2 char\n');
try, v = cross('a','b'); fprintf('OK|%s|class=%s\n', mat2str(v), class(v)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A13|cross(abc,def) size3 char\n');
try, v = cross('abc','def'); fprintf('OK|%s|class=%s\n', mat2str(v), class(v)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A14|cross([1 2],[3 4]) numeric size2\n');
try, v = cross([1 2],[3 4]); fprintf('OK|%s|class=%s\n', mat2str(v), class(v)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A15|cross([1 2 3],[4 5 6]) numeric size3\n');
try, v = cross([1 2 3],[4 5 6]); fprintf('OK|%s|class=%s\n', mat2str(v), class(v)); catch e, fprintf('ERR|%s|%s\n', e.identifier, e.message); end

fprintf('CASE|A16|abs(char) / plus(char,char) / double(char) baseline\n');
try, fprintf('SUBCASE|abs=%s\n', mat2str(abs('a'))); catch e, fprintf('ERR|abs|%s|%s\n', e.identifier, e.message); end
try, fprintf('SUBCASE|plus=%s\n', mat2str('a'+'b')); catch e, fprintf('ERR|plus|%s|%s\n', e.identifier, e.message); end
try, fprintf('SUBCASE|double=%s\n', mat2str(double('a'))); catch e, fprintf('ERR|double|%s|%s\n', e.identifier, e.message); end

fprintf('DONE\n');
