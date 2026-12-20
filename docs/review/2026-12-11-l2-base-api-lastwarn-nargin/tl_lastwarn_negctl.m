% tl_lastwarn_negctl.m -- negative control: is the lastwarn failure load-time or run-time?
% If stdout stays empty (no 'BEFORE'), the identifier is unresolved before execution starts,
% so try/catch inside a script can not observe it.
disp('BEFORE');
x = lastwarn;
disp('AFTER');
