function s = lasterror(status)
%LASTERROR Last error information (not recommended).
%   S = LASTERROR() returns a struct with fields MESSAGE, IDENTIFIER and
%   STACK describing the last error.  In a fresh session MESSAGE and
%   IDENTIFIER are empty and STACK is empty.
%
%   Clean-room implementation.  Documented gaps: the kernel exposes no
%   error-state hook, so only the empty fresh-session state is reported, and
%   the kernel cannot construct a 0-by-0 struct array, so STACK is an empty
%   double placeholder.  The single optional STATUS argument (the
%   LASTERROR('reset') form) is accepted and ignored.

    arguments
        status = ''
    end

    s = struct('message', '', 'identifier', '', 'stack', []);
end
