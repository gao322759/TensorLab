function m = mape(F, A)
%MAPE Mean absolute percentage error.
%   M = MAPE(F,A) returns MEAN(ABS((F-A)./A))*100, where F holds the true
%   values and A the predicted values (MATLAB R2026a convention).
%
%   Clean-room implementation of the documented formula.

    if numel(F) ~= numel(A)
        error('MATLAB:mape:sizeMismatch', 'F and A must have the same number of elements.');
    end
    n = numel(F);
    s = 0;
    for k = 1:n
        if n == 1
            fk = F;
            ak = A;
        else
            fk = F(k);
            ak = A(k);
        end
        s = s + abs((fk - ak) / ak);
    end
    m = 100 * s / n;
end
