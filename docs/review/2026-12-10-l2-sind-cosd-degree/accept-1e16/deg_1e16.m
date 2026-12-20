% deg_1e16.m -- acceptance cell added by team-leader 2026-12-10 20:07 (ruling item 1)
% x = 1e16 exactly; same 4-column layout as deg_grid.m so the row can be read by the same parser
x = 1e16;
s = sind(x); c = cosd(x);
fprintf('p43  %.17g | %.17g | %.17g | %.17g\n', s, 1 ./ s, c, 1 ./ c);
