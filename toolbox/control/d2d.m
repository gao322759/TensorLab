function sysd = d2d(sys, a, b, c)
%D2D Resample a discrete transfer function.
%   SYSD = D2D(SYS,TSNEW) resamples SYS to the new sampling period TSNEW,
%   reading the old sampling time from the model (R2026a form).  The default
%   method is 'zoh', as in R2026a.
%   SYSD = D2D(SYS,TSNEW,METHOD) selects 'zoh' or 'tustin'/'bilinear'.
%   SYSD = D2D(SYS,TSOLD,TSNEW) / D2D(SYS,TSOLD,TSNEW,METHOD) keep the explicit
%   old sampling time (TensorLab legacy form; R2026a reads it from the model).
%
%   Implemented as D2C(METHOD) followed by C2D(METHOD); both methods are
%   available because D2C/C2D implement 'zoh' and 'tustin'.
    arguments
        sys
        a = []
        b = []
        c = []
    end
    method = 'zoh';
    TsOld = [];
    TsNew = [];
    if ischar(a)
        % d2d(sys, METHOD)
        method = a;
        TsNew = [];
    elseif ischar(b)
        % d2d(sys, TSNEW, METHOD)  or  d2d(sys, TSOLD, TSNEW, METHOD)
        if numel(c) == 0
            TsNew = a;
            method = b;
        else
            TsOld = a;
            TsNew = b;
            if ischar(c)
                method = c;
            end
        end
    elseif numel(b) == 0
        % d2d(sys, TSNEW)
        TsNew = a;
    else
        % d2d(sys, TSOLD, TSNEW)
        TsOld = a;
        TsNew = b;
        if ischar(c)
            method = c;
        end
    end
    if numel(TsOld) == 0
        TsOld = sys.Ts;
    end
    if numel(TsNew) == 0
        TsNew = TsOld;
    end
    sysc = d2c(sys, TsOld, method);
    sysd = c2d(sysc, TsNew, method);
end
