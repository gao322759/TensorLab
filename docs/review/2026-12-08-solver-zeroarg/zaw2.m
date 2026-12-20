function ztry(label, code)
fprintf('Z12_%s_START\n', label);
try
  eval(code);
  fprintf('Z12_%s OK\n', label);
catch err
  fprintf('Z12_%s_ID %s\n', label, err.identifier);
  fprintf('Z12_%s_MSG %s\n', label, err.message);
end
end
