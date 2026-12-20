% cr_inner_a.m -- step 1 of the *discriminating* cross-run design: emit one identifiable warning.
% The first design used the same message in both steps, which cannot separate "record cleared"
% from "record overwritten by an identical second value". This one is followed by cr_silent.m.
warning('cr:one', 'first msg');
fprintf('INNERA|hit\n');
