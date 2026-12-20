function mustBeSorted(x)
%MUSTBESORTED Validate that an input is sorted in ascending order.
%   MUSTBESORTED(X) throws an error unless the flattened elements of X are in
%   non-decreasing order.
%
%   Clean-room implementation.  Documented gap: the 'ascend'/'descend' and
%   argument-name forms are not supported.

    n = numel(x);
    r = reshape(x, 1, n);
    for i = 2:n
        if r(i) < r(i - 1)
            error('MATLAB:validators:mustBeSorted', 'Value must be sorted.');
        end
    end
end
