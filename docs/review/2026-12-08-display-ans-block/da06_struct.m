fprintf('T01_STRUCT_BEGIN\n');
s = struct('a', 1, 'b', 2.5);
s
fprintf('T01_STRUCT_END\n');
fprintf('T02_STRUCT_ARRAY_BEGIN\n');
s2 = struct('a', {1, 2});
s2
fprintf('T02_STRUCT_ARRAY_END\n');
