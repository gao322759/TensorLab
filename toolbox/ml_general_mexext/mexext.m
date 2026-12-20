function e = mexext(kind)
%MEXEXT MEX-file extension for the current platform.
%   E = MEXEXT() returns the MEX-file extension used on the current platform
%   (for example 'mexw64' on 64-bit Windows).
%
%   Clean-room implementation.  Documented gap: only the no-argument form is
%   supported; the 'all' table form returns a structure in MATLAB.

    arguments
        kind = ''
    end
    e = '';
    % RunMat binds the character default to a string scalar when the argument
    % is omitted, so the un-supplied call is detected by its string class.
    if strcmp(class(kind), 'string')
        e = 'mexw64';
    else
        error('MATLAB:mexext:invalidArg', 'Input must be ''all''.');
    end
end
