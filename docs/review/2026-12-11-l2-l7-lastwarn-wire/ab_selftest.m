% ab_selftest.m -- tiny probe used to validate _run_probe_ab.ps1 itself.
% Expected on the frozen anchor E223E4F4: A_BUILTIN_IN_EXE=ABSENT, B_LASTMARN_M_EXISTS=True
% (the anchor has no lastwarn builtin, and the toolbox .m is back in place).
disp('AB_SELFTEST_OK');
fprintf('ABV|%s\n', version);
