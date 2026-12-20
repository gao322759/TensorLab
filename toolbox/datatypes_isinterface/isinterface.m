function tf = isinterface(value) %#ok<INUSD>
%ISINTERFACE Determine whether input is a COM interface (always false here).
%   ISINTERFACE requires exactly one input, as in MATLAB R2026a:
%   ISINTERFACE() is rejected with MATLAB:minrhs ("not enough input
%   arguments"). The check is written by hand because RunMat does not reject
%   calls with too few arguments; NARGIN is available in file functions
%   (probe: target/tmp-classify/probe_arity.m).
    arguments
        value
    end
    if nargin < 1
        error('isinterface:minrhs', 'not enough input arguments');
    end
    tf = false;
end
