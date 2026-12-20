function val = optimget(opts, name, default)
% OPTIMGET Query an optimization options structure.
%   VAL = OPTIMGET(OPTS, NAME) returns the value of option NAME stored in OPTS.
%   VAL = OPTIMGET(OPTS, NAME, DEFAULT) additionally returns DEFAULT when the
%   stored value is empty ([]).
%
%   Error behavior aligned with MATLAB R2026a (probed, see
%   docs/review/2026-12-07-optimget-nonexistent-field.md):
%     - empty first argument (isempty(OPTS))       -> returns DEFAULT ([] if not
%       given) without any name or type validation
%     - non-empty non-struct first argument        -> MATLAB:optimget:Arg1NotStruct
%     - NAME is not an OPTIMSET option name        -> MATLAB:optimget:InvalidPropName
%     - NAME is a known option but not a field of
%       OPTS (field lookup is case sensitive)      -> MATLAB:nonExistentField
%       (this holds even when DEFAULT is supplied)
%
%   The list of known option names mirrors what MATLAB's OPTIMSET creates.
    arguments
        opts
        name
        default = []
    end
    if isempty(opts)
        val = default;
        return
    end
    known = {'Display', 'MaxFunEvals', 'MaxIter', 'TolFun', 'TolX', ...
        'FunValCheck', 'OutputFcn', 'PlotFcns', 'ActiveConstrTol', ...
        'Algorithm', 'AlwaysHonorConstraints', 'DerivativeCheck', ...
        'Diagnostics', 'DiffMaxChange', 'DiffMinChange', 'FinDiffRelStep', ...
        'FinDiffType', 'GoalsExactAchieve', 'GradConstr', 'GradObj', ...
        'HessFcn', 'Hessian', 'HessMult', 'HessPattern', 'HessUpdate', ...
        'InitBarrierParam', 'InitTrustRegionRadius', 'Jacobian', ...
        'JacobMult', 'JacobPattern', 'LargeScale', 'MaxNodes', ...
        'MaxPCGIter', 'MaxProjCGIter', 'MaxSQPIter', 'MaxTime', ...
        'MeritFunction', 'MinAbsMax', 'NoStopIfFlatInfeas', ...
        'ObjectiveLimit', 'PhaseOneTotalScaling', 'Preconditioner', ...
        'PrecondBandWidth', 'RelLineSrchBnd', 'RelLineSrchBndDuration', ...
        'ScaleProblem', 'SubproblemAlgorithm', 'TolCon', 'TolConSQP', ...
        'TolGradCon', 'TolPCG', 'TolProjCG', 'TolProjCGAbs', 'TypicalX', ...
        'UseParallel'};
    if ~isstruct(opts)
        error('MATLAB:optimget:Arg1NotStruct', 'first argument must be an options structure created by optimset');
    end
    if ~ischar(name)
        error('MATLAB:optimget:InvalidPropName', 'option name must be a character vector');
    end
    matched = false;
    for i = 1:numel(known)
        if strcmpi(name, known{i})
            matched = true;
        end
    end
    if ~matched
        error('MATLAB:optimget:InvalidPropName', 'option name not recognized; see optimset for the list of valid option names');
    end
    if ~isfield(opts, name)
        error('MATLAB:nonExistentField', 'unrecognized field name in the options structure');
    end
    val = getfield(opts, name);
    if isempty(val)
        val = default;
    end
end
