function [h, p, ci] = vartest(x, v, alpha)
%VARTEST One-sample chi-square test for a variance (subset).
%   H = VARTEST(X,V) tests the null hypothesis that X comes from a normal
%   distribution with variance V, against the two-sided alternative.
%   [H,P,CI] = VARTEST(X,V,ALPHA) also returns the p-value and the
%   100*(1-ALPHA)% confidence interval for the variance.
    arguments
        x
        v double
        alpha double = 0.05
    end
    % R2026a: stats:vartest:BadAlpha — ALPHA must be a scalar strictly inside (0,1).
    % V itself is not range-checked here: R2026a accepts V = 0 and returns
    % p = 0 with an unbounded interval (see docs/review/2026-12-07-validation-19).
    if numel(alpha) ~= 1 || ~(alpha > 0) || ~(alpha < 1)
        error('vartest:BadAlpha', 'alpha must be a scalar strictly between 0 and 1');
    end
    x = reshape(x, numel(x), 1);
    n = numel(x);
    df = n - 1;
    s2 = var(x);
    chi2 = df * s2 / v;
    lo = chi2cdf(chi2, df);
    p = 2 * min(lo, 1 - lo);
    p = min(p, 1);
    h = p < alpha;
    cil = df * s2 / chi2inv(1 - alpha / 2, df);
    cih = df * s2 / chi2inv(alpha / 2, df);
    ci = [cil, cih];
end
