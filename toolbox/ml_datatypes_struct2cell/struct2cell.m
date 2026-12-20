function c = struct2cell(s)
%STRUCT2CELL Convert a structure to a cell array of its field values.
%   C = STRUCT2CELL(S) returns a column cell array whose elements are the
%   values of the fields of the scalar structure S, in field order.
%
%   Clean-room implementation.  Documented gap: only scalar structures are
%   supported (structure arrays are not supported by the kernel).

    if ~strcmp(class(s), 'struct')
        c = {};
        error('MATLAB:struct2cell:notAStruct', 'Input must be a structure.');
    end
    f = fieldnames(s);
    n = numel(f);
    if n == 0
        c = {};
        return;
    end
    c = cell(n, 1);
    for i = 1:n
        nm = char(f(i));
        c{i} = s.(nm);
    end
end
