function C = tensorprod(A, B, dimA, dimB)
%TENSORPROD Tensor product with dimension contraction.
%   C = TENSORPROD(A,B,DIMA,DIMB) contracts dimension DIMA of A with
%   dimension DIMB of B, summing the products over that dimension:
%       C = A*B          for DIMA=2, DIMB=1
%       C = A.'*B        for DIMA=1, DIMB=1
%       C = A*B.'        for DIMA=2, DIMB=2
%       C = A.'*B.'      for DIMA=1, DIMB=2
%
%   Algorithm (clean-room): definition of the tensor product reduction,
%   expressed with the matrix product and transpose operators (Einstein
%   summation over the contracted index). Scalar dimension arguments on
%   2-D inputs are supported; vector dimension lists and N-D operands are
%   documented gaps. No MathWorks sources were consulted.
%
%   See also KRON, MTIMES.

    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single')) || ~(strcmp(class(B), 'double') || strcmp(class(B), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isscalar(dimA) && isscalar(dimB))
        error('MATLAB:tensorprod:DimArg', 'Dimension arguments must be scalar integers.');
    end

    C = A;
    if dimA == 2 && dimB == 1
        if size(A, 2) ~= size(B, 1)
            error('MATLAB:tensorprod:SizeMismatch', 'Contracted dimensions must have the same length.');
        end
        C = A * B;
    elseif dimA == 1 && dimB == 1
        if size(A, 1) ~= size(B, 1)
            error('MATLAB:tensorprod:SizeMismatch', 'Contracted dimensions must have the same length.');
        end
        C = A.' * B;
    elseif dimA == 2 && dimB == 2
        if size(A, 2) ~= size(B, 2)
            error('MATLAB:tensorprod:SizeMismatch', 'Contracted dimensions must have the same length.');
        end
        C = A * B.';
    elseif dimA == 1 && dimB == 2
        if size(A, 1) ~= size(B, 2)
            error('MATLAB:tensorprod:SizeMismatch', 'Contracted dimensions must have the same length.');
        end
        C = A.' * B.';
    else
        error('MATLAB:tensorprod:UnsupportedDim', 'Only scalar dimensions 1 or 2 are supported.');
    end
end
