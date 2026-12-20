m = [1 -2i];
fprintf('mat_size=%d %d class=%s\n', size(m), class(m));
fprintf('m11=%s\n', num2str(m(1,1)));
if numel(m) > 1
    fprintf('m12=%s\n', num2str(m(1,2)));
else
    fprintf('m12=<none, numel=1>\n');
end
