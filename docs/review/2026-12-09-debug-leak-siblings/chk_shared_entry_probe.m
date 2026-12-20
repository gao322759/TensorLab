function emit(tag, f)
try
    f();
catch err
    fprintf('%s|ID=%s|MSG=%s\n', tag, err.identifier, err.message);
end
end

% Decisive probe: does the SHARED ENTRY (value_into_tensor_impl) actually
% convert char -> double when the door is open? MATLAB truth:
%   sum('abc')   = 294      (double([97 98 99]))
%   double('abc')= [97 98 99]
%   class angle: numel('abc') = 3
% Under a closed door these must error with "unsupported input type char".
emit('S1_sum_char', @() fprintf('S1=%g\n', sum('abc')));
emit('S2_double_char', @() fprintf('S2=%g,%g,%g\n', double('abc')));
emit('S3_numel_char', @() fprintf('S3=%g\n', numel('abc')));
emit('S4_mean_char', @() fprintf('S4=%g\n', mean('abc')));
emit('S5_max_char', @() fprintf('S5=%g\n', max('abc')));
