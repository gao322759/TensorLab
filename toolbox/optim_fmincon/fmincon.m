function [x, fval, exitflag] = fmincon(fun, x0, A, b, Aeq, beq, lb, ub, nonlcon, options)
%FMINCON Constrained nonlinear minimization (exterior penalty + pattern search).
%   X = FMINCON(FUN,X0,A,B) minimizes FUN subject to A*X <= B.
%   X = FMINCON(FUN,X0,A,B,AEQ,BEQ,LB,UB) also honors equalities and bounds.
%
%   Implementation: sequential exterior penalty with a Hooke-Jeeves inner
%   pattern search (Nocedal & Wright, Numerical Optimization, 2nd ed., ch.17;
%   Hooke & Jeeves, J. ACM 8(2), 1961).
%   Non-linear constraints (NONLCON) are not supported by this kernel build.
    arguments
        fun
        x0
        A = []
        b = []
        Aeq = []
        beq = []
        lb = []
        ub = []
        nonlcon = []
        options = []
    end
    % R2026a: optimlib:fmincon:EmptyX — an empty start point is not a problem.
    % Without this guard an empty X0 silently yields x = zeros(0,1), fval = 0,
    % i.e. an illegal problem reported as a successful minimisation.
    if isempty(x0)
        error('fmincon:EmptyX', 'initial point x0 must not be empty');
    end
    n = numel(x0);
    x = x0(:);
    lo = -1e6 * ones(n, 1);
    hi = 1e6 * ones(n, 1);
    if ~isempty(lb)
        if numel(lb) == 1
            lo = lb * ones(n, 1);
        else
            lo = lb(:);
        end
    end
    if ~isempty(ub)
        if numel(ub) == 1
            hi = ub * ones(n, 1);
        else
            hi = ub(:);
        end
    end
    for k = 1:n
        if x(k) < lo(k)
            x(k) = lo(k);
        end
        if x(k) > hi(k)
            x(k) = hi(k);
        end
    end

    mu = 10;
    for stage = 1:4
        step = 1;
        fbest = 1e300;
        for it = 1:150
            improved = 0;
            for k = 1:n
                for s = 1:2
                    cand = x;
                    if s == 1
                        cand(k) = cand(k) + step;
                    else
                        cand(k) = cand(k) - step;
                    end
                    if cand(k) >= lo(k) && cand(k) <= hi(k)
                        p = fun(cand);
                        if ~isempty(A)
                            v = A * cand - b;
                            for j = 1:numel(v)
                                if v(j) > 0
                                    p = p + mu * v(j) * v(j);
                                end
                            end
                        end
                        if ~isempty(Aeq)
                            v = Aeq * cand - beq;
                            for j = 1:numel(v)
                                p = p + mu * v(j) * v(j);
                            end
                        end
                        if p < fbest
                            fbest = p;
                            x = cand;
                            improved = 1;
                        end
                    end
                end
            end
            if improved == 0
                step = step * 0.5;
                if step < 1e-9
                    break
                end
            end
        end
        mu = mu * 10;
    end

    % --- feasibility restoration for linear inequalities ---------------------
    % The exterior-penalty stage above converges to a point that may violate
    % A*x <= b by O(1/mu). MATLAB returns a feasible iterate, so project onto
    % the feasible set (bounds + half-spaces).
    x = project_point(x, lo, hi, A, b, n);

    % --- projected pattern search (polish) -----------------------------------
    % Candidates are projected back onto the feasible set before evaluation, so
    % the optimum can slide along an active constraint (corner solutions). Only
    % feasible points are ever accepted: the returned point satisfies the
    % constraints exactly instead of only up to the penalty weight.
    fcur = fun(x);
    step = 1;
    for it = 1:400
        improved = 0;
        for k = 1:n
            for s = 1:2
                cand = x;
                if s == 1
                    cand(k) = cand(k) + step;
                else
                    cand(k) = cand(k) - step;
                end
                cand = project_point(cand, lo, hi, A, b, n);
                p = fun(cand);
                if p < fcur - 1e-14
                    fcur = p;
                    x = cand;
                    improved = 1;
                end
            end
        end
        % Paired moves: a coordinate step alone cannot follow an active
        % constraint, so also try (k +, l -) for every ordered pair.
        if n > 1 && n <= 6
            for k = 1:n
                for l = 1:n
                    if k ~= l
                        cand = x;
                        cand(k) = cand(k) + step;
                        cand(l) = cand(l) - step;
                        cand = project_point(cand, lo, hi, A, b, n);
                        p = fun(cand);
                        if p < fcur - 1e-14
                            fcur = p;
                            x = cand;
                            improved = 1;
                        end
                    end
                end
            end
        end
        if improved == 0
            step = step * 0.5;
            if step < 1e-12
                break
            end
        end
    end

    % Exact feasibility projection for linear equalities.

    if ~isempty(Aeq)
        r = Aeq * x - beq;
        try
            corr = Aeq' * ((Aeq * Aeq') \ r);
        catch
            corr = Aeq' * pinv(Aeq * Aeq') * r;
        end
        x = x - corr;
    end

    x = x(:);
    fval = fun(x);
    viol = 0;
    if ~isempty(A)
        v = A * x - b;
        for k = 1:numel(v)
            if v(k) > viol
                viol = v(k);
            end
        end
    end
    if ~isempty(Aeq)
        v = abs(Aeq * x - beq);
        for k = 1:numel(v)
            if v(k) > viol
                viol = v(k);
            end
        end
    end
    for k = 1:n
        if lo(k) > -1e5 && lo(k) - x(k) > viol
            viol = lo(k) - x(k);
        end
        if hi(k) < 1e5 && x(k) - hi(k) > viol
            viol = x(k) - hi(k);
        end
    end
    if viol <= 1e-6
        exitflag = 1;
    else
        exitflag = -2;
    end
end

function y = project_point(y, lo, hi, A, b, n)
%PROJECT_POINT Orthogonal projection onto { lb <= y <= ub, A*y <= b }.
    for j = 1:n
        if y(j) < lo(j)
            y(j) = lo(j);
        end
        if y(j) > hi(j)
            y(j) = hi(j);
        end
    end
    if isempty(A)
        return
    end
    nrow = size(A, 1);
    for pass = 1:50
        vmax = 0;
        iv = 0;
        for k = 1:nrow
            bk = b;
            if numel(b) > 1
                bk = b(k);
            end
            v = 0;
            for j = 1:n
                v = v + A(k, j) * y(j);
            end
            v = v - bk;
            if v > vmax
                vmax = v;
                iv = k;
            end
        end
        if iv == 0 || vmax <= 1e-14
            break
        end
        na = 0;
        for j = 1:n
            na = na + A(iv, j) ^ 2;
        end
        if na <= 0
            break
        end
        for j = 1:n
            y(j) = y(j) - A(iv, j) * vmax / na;
        end
        for j = 1:n
            if y(j) < lo(j)
                y(j) = lo(j);
            end
            if y(j) > hi(j)
                y(j) = hi(j);
            end
        end
    end
end
