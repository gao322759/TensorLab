function v = ddeget(s, name, varargin)
%DDEGET Get a DDE option value.
%   V = DDEGET(S,NAME) returns option NAME from options structure S (or []).
%   V = DDEGET(S,NAME,DEFAULT) returns DEFAULT when the option is not set.
%
%   Clean-room implementation.

    nm = char(name);
    names = {'RelTol', 'AbsTol', 'NormControl', 'InitialStep', 'MaxStep', ...
             'Events', 'OutputFcn', 'OutputSel', 'Refine', 'Stats', ...
             'InitialY', 'Jumps'};
    known = false;
    for k = 1:numel(names)
        if strcmpi(nm, char(names(k)))
            known = true;
        end
    end
    if ~known
        error('MATLAB:ddeget:invalidName', 'Unrecognized option name.');
    end
    v = [];
    has = false;
    if isfield(s, nm)
        val = s.(nm);
        if ~isempty(val)
            v = val;
            has = true;
        end
    end
    if ~has
        if nargin >= 3
            v = varargin{1};
        end
    end
end
