names = {'sind','cosd','secd','cscd','cotd','atand','asind','acscd','asecd','acotd','atan2d','sech'};
for i = 1:numel(names)
    n = names{i};
    w = which(n);
    fprintf('W %s -> %s\n', n, w);
end
fprintf('PATHDEF %s\n', 'n/a');
