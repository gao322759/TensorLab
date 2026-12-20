function d = date()
%DATE Current date string.
%   D = DATE returns the current date as a character vector in the form
%   'dd-mmm-yyyy' (11 characters).
%
%   Algorithm (clean-room): formats the kernel NOW time through the
%   two-argument DATESTR format. No MathWorks sources were consulted.
%
%   See also NOW, CLOCK, DATESTR.

    d = datestr(now(), 'dd-mmm-yyyy');
end
