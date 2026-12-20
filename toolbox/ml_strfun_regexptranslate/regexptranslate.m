function s = regexptranslate(op, str)
%REGEXPTRANSLATE Translate wildcard/escape text for regular expressions.
%   S = REGEXPTRANSLATE('escape',STR) escapes regular-expression
%   metacharacters.  S = REGEXPTRANSLATE('wildcard',STR) converts the
%   wildcard pattern (* and ?) to a regular expression.
%
%   Clean-room implementation of the documented translation rules.

    if ~strcmp(class(str), 'char')
        error('MATLAB:regexptranslate:invalidInput', 'STR must be a character vector.');
    end
    a = double(str);
    n = numel(a);
    out = zeros(1, 2 * n + 2);
    m = 0;

    if strcmp(op, 'escape')
        for i = 1:n
            c = a(i);
            if c == 92 || c == 94 || c == 36 || c == 46 || c == 42 || c == 43 || c == 63 || c == 40 || c == 41 || c == 91 || c == 93 || c == 123 || c == 125 || c == 124
                m = m + 1;
                out(m) = 92;
            end
            m = m + 1;
            out(m) = c;
        end
    elseif strcmp(op, 'wildcard')
        for i = 1:n
            c = a(i);
            if c == 42
                m = m + 1;
                out(m) = 46;
                m = m + 1;
                out(m) = 42;
            elseif c == 63
                m = m + 1;
                out(m) = 46;
            else
                if c == 92 || c == 94 || c == 36 || c == 46 || c == 42 || c == 43 || c == 63 || c == 40 || c == 41 || c == 91 || c == 93 || c == 123 || c == 125 || c == 124
                    m = m + 1;
                    out(m) = 92;
                end
                m = m + 1;
                out(m) = c;
            end
        end
    else
        error('MATLAB:regexptranslate:invalidOption', 'Option must be ''escape'' or ''wildcard''.');
    end

    s = char(out(1:m));
end
