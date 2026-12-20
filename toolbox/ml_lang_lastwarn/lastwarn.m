function [msg, id] = lastwarn(status)
%LASTWARN Last warning message.
%   MSG = LASTWARN() returns the last warning message, or the empty
%   character vector when no warning has been issued.  [MSG,ID] = LASTWARN()
%   also returns the warning identifier.
%
%   Clean-room implementation.  Documented gaps: the kernel exposes no
%   warning state, so this implementation always reports the empty
%   fresh-session state.  The single optional STATUS argument (the
%   LASTWARN('') reset form) is accepted and ignored.

    arguments
        status = ''
    end

    msg = '';
    id = '';
end
