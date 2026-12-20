function o = odeset(varargin)
%ODESET Create or modify an ODE options structure.
%   O = ODESET('NAME1',VALUE1,...) returns an options structure with the given
%   option fields set.  O = ODESET() returns an empty options structure.
%
%   Clean-room implementation of the documented name/value semantics.

    names = {'RelTol', 'AbsTol', 'NormControl', 'NonNegative', 'OutputFcn', ...
             'OutputSel', 'Refine', 'Stats', 'InitialStep', 'MaxStep', ...
             'MaxOrder', 'BDF', 'Events', 'Jacobian', 'JConstant', ...
             'JPattern', 'Vectorized', 'Mass', 'MStateDependence', ...
             'MvPattern', 'MassSingular', 'InitialSlope'};
    n = numel(varargin);
    if mod(n, 2) ~= 0
        error('MATLAB:odeset:invalidArg', 'Options must be specified as name/value pairs.');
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
            error('MATLAB:odeset:invalidName', 'Unrecognized option name.');
        end
        o.(name) = varargin{i + 1};
        i = i + 2;
    end
end
