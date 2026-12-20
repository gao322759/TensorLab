function z = zscore(x, flag)
%ZSCORE Standardized z-scores.
%   Z = ZSCORE(X)   centers to mean 0 and scales by the sample std (N-1).
%   Z = ZSCORE(X,1) scales by the population std (N).
%
%   When the standard deviation is zero (single element, or a constant vector)
%   MATLAB returns zeros instead of 0/0 = NaN; MATCHED here.
    arguments
        x
        flag double = 0
    end
    mu = mean(x);
    if flag == 0
        s = std(x);
    else
        s = std(x, 1);
    end
    z = x - mu;
    if s == 0
        z = z * 0;
    else
        z = z ./ s;
    end
end
