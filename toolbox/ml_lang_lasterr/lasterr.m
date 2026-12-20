function [msg, id] = lasterr(status)
%LASTERR Last error message (not recommended).
%   MSG = LASTERR() returns the last error message.  In a fresh session this
%   is the empty character vector.  [MSG,ID] = LASTERR() also returns the
%   error identifier.
%
%   Clean-room implementation.  Documented gaps: the kernel exposes no
%   error-state hook, so this implementation always reports the empty
%   fresh-session state.  The single optional STATUS argument (the
%   LASTERR('') reset form) is accepted and ignored.

    arguments
        status = ''
    end

    msg = '';
    id = '';
end
