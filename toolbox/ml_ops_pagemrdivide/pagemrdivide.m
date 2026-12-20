function Z = pagemrdivide(X, Y)
%PAGEMRDIVIDE Page-wise matrix right division.
%   Z = PAGEMRDIVIDE(X,Y) computes X/Y for each 2-D page of X and Y. For
%   2-D inputs Z equals X/Y.
%
%   Algorithm (clean-room): right division (definition of the page-wise
%   operation). No MathWorks sources were consulted.
%
%   Note: N-D page input is a documented kernel gap (the RunMat m layer
%   cannot create N-D arrays inside user functions).
%
%   See also PAGEMLDIVIDE, PAGECTRANSPOSE, MRDIVIDE.

    if ~(strcmp(class(X), 'double') || strcmp(class(X), 'single')) || ~(strcmp(class(Y), 'double') || strcmp(class(Y), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if size(X, 2) ~= size(Y, 2)
        error('MATLAB:pagemrdivide:SizeMismatch', 'Page dimensions must agree.');
    end

    Z = X / Y;
end
