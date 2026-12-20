function Z = pagemldivide(X, Y)
%PAGEMLDIVIDE Page-wise matrix left division.
%   Z = PAGEMLDIVIDE(X,Y) computes X\Y for each 2-D page of X and Y. For
%   2-D inputs Z equals X\Y.
%
%   Algorithm (clean-room): solution of the linear system (definition of
%   the page-wise operation). No MathWorks sources were consulted.
%
%   Note: N-D page input is a documented kernel gap (the RunMat m layer
%   cannot create N-D arrays inside user functions).
%
%   See also PAGEMRDIVIDE, PAGECTRANSPOSE, MLDIVIDE.

    if ~(strcmp(class(X), 'double') || strcmp(class(X), 'single')) || ~(strcmp(class(Y), 'double') || strcmp(class(Y), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if size(X, 1) ~= size(Y, 1)
        error('MATLAB:pagemldivide:SizeMismatch', 'Page dimensions must agree.');
    end

    Z = X \ Y;
end
