% Single-output pzmap probe for pzplot-abnormal-7: the case used [p,z]=pzmap(1);
% MATLAB answered "Wrong number of input arguments." for that form, so this probe
% isolates whether the message is about the argument or the output arity.
fprintf('CASE pzplot-abnormal-7-pzmap1out\n');
try
  clear;
  p = pzmap([]);
  fprintf('NOERR pzplot-abnormal-7-pzmap1out\n');
catch err
  fprintf('ERR pzplot-abnormal-7-pzmap1out ID <%s>\n', err.identifier);
  fprintf('ERR pzplot-abnormal-7-pzmap1out MSG <%s>\n', err.message);
end
