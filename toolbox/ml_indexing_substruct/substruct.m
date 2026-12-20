function s = substruct(type, subs)
%SUBSTRUCT Create a subscript structure for subsref/subsasgn.
%   S = SUBSTRUCT(TYPE,SUBS) returns a scalar structure with fields 'type' and
%   'subs' describing one indexing operation.
%
%   Clean-room implementation.

    s = struct('type', type, 'subs', []);
    s.subs = subs;
end
