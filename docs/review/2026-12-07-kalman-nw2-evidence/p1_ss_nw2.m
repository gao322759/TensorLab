B = [1 0; 0 1]; D = [0 0];
sys = ss([-1 0;0 -2], B, [1 0], D);
disp(size(sys.B));
disp(size(sys.D));
disp('__CASE_END__');
