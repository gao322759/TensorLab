function f = fcnchk(fun, kind, nargs)
%FCNCHK Check function handle or function name.
%   F = FCNCHK(FUN) returns FUN unchanged when it is a function handle and
%   returns a function handle to the named function when FUN is a character
%   vector naming an existing function.
%
%   Clean-room implementation.  Documented gap: the KIND/NARGS form,
%   'vectorized' argument checking and character expressions (deprecated
%   inline objects) are not supported.

    if nargin < 1
        error('MATLAB:fcnchk:NotEnoughInputs', 'FCNCHK requires at least one input.');
    end
    if isa(fun, 'function_handle')
        f = fun;
        return;
    end
    if ischar(fun)
        f = str2func(fun);
        return;
    end
    error('MATLAB:fcnchk:InvalidFun', 'FUN must be a function handle or a function name.');
end
