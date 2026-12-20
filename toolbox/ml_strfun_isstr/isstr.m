function tf = isstr(x)
%ISSTR True for character array (legacy).
%   TF = ISSTR(X) returns true when X is a character array.
%
%   Clean-room implementation.

    tf = strcmp(class(x), 'char');
end
