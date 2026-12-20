fprintf('Z13_START\n');
try
  [a,b] = zam_sa(@fnA, [0;0], [], [], []);
  fprintf('Z13_NAMED a=%s b=%s\n', mat2str(a), mat2str(b));
catch err
  fprintf('Z13_NAMED_ID %s\n', err.identifier);
  fprintf('Z13_NAMED_MSG %s\n', err.message);
end
try
  [c,d] = zam_sa(@(x) (x-1)^2, [0;0], [], [], []);
  fprintf('Z13_ANON c=%s d=%s\n', mat2str(c), mat2str(d));
catch err
  fprintf('Z13_ANON_ID %s\n', err.identifier);
  fprintf('Z13_ANON_MSG %s\n', err.message);
end
fprintf('Z13_END\n');
