function tf = istabular(value) %#ok<INUSD>
%ISTABULAR Determine whether input is a table or timetable (always false).
%   TensorLab has no table/timetable types, so every input returns false,
%   matching R2026a behaviour for numeric, character and struct inputs.
%   ISTABULAR requires exactly one input, as in MATLAB R2026a:
%   ISTABULAR() is rejected with MATLAB:minrhs ("not enough input
%   arguments"). The check is written by hand because RunMat does not reject
%   calls with too few arguments; NARGIN is available in file functions
%   (probe: target/tmp-classify/probe_arity.m).
    arguments
        value
    end
    if nargin < 1
        error('istabular:minrhs', 'not enough input arguments');
    end
    tf = false;
end
