names = {'bwareaopen','bwconncomp','bwdist','bwlabel','colamd','colperm','dmperm','imclose','imdilate','imerode','imfill','imopen','ode45','ode78','ode89','pagepinv','pzplot','spfun','strel'};
for i = 1:numel(names)
    fprintf('=== %s ===\n', names{i});
    w = which(names{i}, '-all');
    if isempty(w)
        fprintf('  (none)\n');
    else
        for j = 1:numel(w)
            fprintf('  %s\n', w{j});
        end
    end
end
fprintf('=== END ===\n');
