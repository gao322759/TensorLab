fprintf('Z25_START\n');
try
  [x,f] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z25_OK %s %s\n', mat2str(x), mat2str(f));
catch err
  fprintf('Z25_ID %s\n', err.identifier);
  fprintf('Z25_MSG %s\n', err.message);
end
fprintf('Z25_END\n');
