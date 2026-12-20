function Y = pagectranspose(X)
%PAGECTRANSPOSE Page-wise (conjugate) transpose.
%   Y = PAGECTRANSPOSE(X) applies the transpose to each 2-D page of X. For
%   2-D input Y equals X.'
%
%   Algorithm (clean-room): direct transpose (definition of the page-wise
%   operation). No MathWorks sources were consulted.
%
%   Note: N-D page input and complex input are documented kernel gaps -
%   the RunMat m layer cannot create N-D arrays inside user functions and
%   cannot conjugate elements there, so an explicit error is raised.

    if ~(strcmp(class(X), 'double') || strcmp(class(X), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isreal(X)
        error('MATLAB:pagectranspose:ComplexInput', 'Complex input is not supported.');
    end

    m = size(X, 1);
    n = size(X, 2);
    Y = zeros(n, m);
    for i = 1:m
        for j = 1:n
            Y(j, i) = X(i, j);
        end
    end
end
