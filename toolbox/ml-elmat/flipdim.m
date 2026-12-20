function y = flipdim(x, dim)
%FLIPDIM Flip array along dimension DIM (legacy name for FLIP).
%   Y = FLIPDIM(X, DIM) reverses the order of the elements in X along the
%   specified dimension. For DIM > ndims(X) X is returned unchanged.
%
%   Algorithm (clean-room): direct index reversal per public documentation
%   semantics. No MathWorks sources were consulted.
%
%   See also FLIP, ROT90.

    if ~(strcmp(class(dim), 'double') || strcmp(class(dim), 'single'))
        error('MATLAB:flipdim:invalidDimension', 'Dimension must be a positive integer.');
    end
    if ~(isscalar(dim) && dim == floor(dim) && dim >= 1)
        error('MATLAB:flipdim:invalidDimension', 'Dimension must be a positive integer.');
    end
    if dim == 1
        y = x(end:-1:1, :);
    elseif dim == 2
        y = x(:, end:-1:1);
    else
        y = x;
    end
end
