function flag = isdt(sys)
%ISDT True for discrete-time models.
%   FLAG = ISDT(SYS) returns 1 if SYS has a non-zero sample time.
%   A static gain (0th-order model, Ts = 0) counts as BOTH continuous and
%   discrete time, matching MATLAB R2026a: ISDT(TF([1],[1])) == 1 while
%   ISDT(TF([1],[1 1])) == 0 (measured on R2026a, see
%   docs/review/2026-12-07-l7-fix-26fail-toolbox-lead.md).
    arguments
        sys
    end
    if strcmp(class(sys), 'tf')
        if sys.Ts ~= 0
            flag = 1;
            return
        end
        % Ts == 0: 0th-order (static gain) model has no sampling dynamics, so
        % MATLAB reports it as discrete-time as well.
        if numel(sys.Denominator) == 1
            flag = 1;
        else
            flag = 0;
        end
        return
    end
    if sys.Ts == 0
        flag = 0;
    else
        flag = 1;
    end
end
