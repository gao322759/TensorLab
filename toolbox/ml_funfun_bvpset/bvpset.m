function o = bvpset(varargin)
%BVPSET Create or modify a BVP options structure.
%   O = BVPSET('NAME1',VALUE1,...) returns a BVP options structure.
%
%   Clean-room implementation.

    names = {'RelTol', 'AbsTol', 'Nmax', 'Stats', 'Vectorized', ...
             'FJacobian', 'BCJacobian', 'SingularTerm'};
    n = numel(varargin);
    if mod(n, 2) ~= 0
        error('MATLAB:bvpset:invalidArg', 'Options must be specified as name/value pairs.');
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
            error('MATLAB:bvpset:invalidName', 'Unrecognized option name.');
        end
        o.(name) = varargin{i + 1};
        i = i + 2;
    end
end
