function tf = isfloat(x)
%ISFLOAT True for floating-point arrays.
%   TF = ISFLOAT(X) returns logical true when X is of class double or single.
%
%   Clean-room implementation.

    c = class(x);
    tf = false;
    if strcmp(c, 'double')
        tf = true;
    elseif strcmp(c, 'single')
        tf = true;
    end
end
