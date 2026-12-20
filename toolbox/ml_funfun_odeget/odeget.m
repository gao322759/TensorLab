function v = odeget(s, name, varargin)
%ODEGET Get an ODE option value.
%   V = ODEGET(S,NAME) returns the value of option NAME from the options
%   structure S, or [] when unset.  V = ODEGET(S,NAME,DEFAULT) returns DEFAULT
%   when the option is not set.
%
%   Clean-room implementation.

    nm = char(name);
    names = {'RelTol', 'AbsTol', 'NormControl', 'NonNegative', 'OutputFcn', ...
             'OutputSel', 'Refine', 'Stats', 'InitialStep', 'MaxStep', ...
             'MaxOrder', 'BDF', 'Events', 'Jacobian', 'JConstant', ...
             'JPattern', 'Vectorized', 'Mass', 'MStateDependence', ...
             'MvPattern', 'MassSingular', 'InitialSlope'};
    known = false;
    for k = 1:numel(names)
        if strcmpi(nm, char(names(k)))
            known = true;
        end
    end
    if ~known
        error('MATLAB:odeget:invalidName', 'Unrecognized option name.');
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
