function tf = isjava(value) %#ok<INUSD>
%ISJAVA Determine whether input is a Java object (always false here).
%   ISJAVA requires exactly one input, as in MATLAB R2026a: ISJAVA() is
%   rejected with MATLAB:minrhs ("not enough input arguments"). The check is
%   written by hand because RunMat does not reject calls with too few
%   arguments; NARGIN is available in file functions (probe:
%   target/tmp-classify/probe_arity.m).
    arguments
        value
    end
    if nargin < 1
        error('isjava:minrhs', 'not enough input arguments');
    end
    tf = false;
end
