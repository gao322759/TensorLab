function tf = isstruct(x)
%ISSTRUCT True for structure arrays.
%   TF = ISSTRUCT(X) returns logical true when X is a structure.
%
%   Clean-room implementation.

    tf = strcmp(class(x), 'struct');
end
