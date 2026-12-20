function tf = isenum(x)
%ISENUM True for enumeration class instances.
%   TF = ISENUM(X) returns logical true when X is an instance of an
%   enumeration class.
%
%   Clean-room implementation.  Documented gap: enumeration classes and
%   classdef are not supported by the kernel, so no value can be an
%   enumeration instance and this always returns false.
%
%   ISENUM requires exactly one input, as in MATLAB R2026a: ISENUM() is
%   rejected with MATLAB:minrhs ("not enough input arguments").
%   The arity check is written by hand: RunMat does NOT reject a call with
%   too few arguments even when the arguments block declares the parameter as
%   required (probe: target/tmp-classify/probe_arity.m). NARGIN *is* available
%   in file functions under RunMat (same probe), which supersedes the blanket
%   K1 claim that nargin is unsupported.

    arguments
        x
    end
    if nargin < 1
        error('isenum:minrhs', 'not enough input arguments');
    end
    tf = false;
end
