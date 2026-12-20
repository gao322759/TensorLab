function o = ddeset(varargin)
%DDESET Create or modify a DDE options structure.
%   O = DDESET('NAME1',VALUE1,...) returns a DDE options structure.
%
%   Clean-room implementation.

    names = {'RelTol', 'AbsTol', 'NormControl', 'InitialStep', 'MaxStep', ...
             'Events', 'OutputFcn', 'OutputSel', 'Refine', 'Stats', ...
             'InitialY', 'Jumps'};
    n = numel(varargin);
    if mod(n, 2) ~= 0
        error('MATLAB:ddeset:invalidArg', 'Options must be specified as name/value pairs.');
    end
    o = struct();
    i = 1;
    while i <= n
        name = char(varargin{i});
        known = false;
        for k = 1:numel(names)
            if strcmpi(name, char(names(k)))
                known = true;
            end
        end
        if ~known
            error('MATLAB:ddeset:invalidName', 'Unrecognized option name.');
        end
        o.(name) = varargin{i + 1};
        i = i + 2;
    end
end
