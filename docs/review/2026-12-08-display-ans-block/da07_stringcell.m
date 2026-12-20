fprintf('N01_STRINGSCALAR_BEGIN\n');
"hello"
fprintf('N01_STRINGSCALAR_END\n');
fprintf('N02_STRINGARRAY_BEGIN\n');
["a" "bb"]
fprintf('N02_STRINGARRAY_END\n');
fprintf('N03_CELL_NESTED_BEGIN\n');
{1, 'a'; [1 2], {3}}
fprintf('N03_CELL_NESTED_END\n');
