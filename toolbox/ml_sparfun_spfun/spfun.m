function T = spfun(fcn, S)
%SPFUN Apply a function to the nonzero elements of a sparse matrix.
%   T = SPFUN(FCN,S) applies FCN to the nonzero elements of S and keeps the
%   sparsity pattern (zeros stay zero). FCN must accept and return a
%   scalar; use an anonymous function such as SPFUN(@(x) x+1, S) or a
%   function handle such as @sqrt.
%
%   Algorithm (clean-room): direct elementwise application over the stored
%   pattern. No MathWorks sources were consulted.
%
%   Argument checking order (aligned with MATLAB R2026a, measured):
%     1) arity      -> 'MATLAB:minrhs'                        (SPFUN('sqrt') errors)
%     2) FCN type   -> 'MATLAB:feval:argMustBeStringOrHandle'  (SPFUN(1,S) errors)
%     3) S class    -> 'MATLAB:math:mustBeFloat'               (SPFUN(@sqrt,'abc') errors)
%   Step 2 must precede step 3: MATLAB reports the FCN problem even when S is
%   also invalid. A char FCN is accepted and normalised via STR2FUNC.

    if nargin < 2
        error('MATLAB:minrhs', 'Not enough input arguments.');
    end

    if ~isa(fcn, 'function_handle') && ~ischar(fcn)
        error('MATLAB:feval:argMustBeStringOrHandle', ...
              'First argument must be a function handle or a character vector naming a function.');
    end

    if ischar(fcn)
        fcn = str2func(fcn);
    end

    if ~(strcmp(class(S), 'double') || strcmp(class(S), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    A = full(S);
    m = size(A, 1);
    n = size(A, 2);
    B = zeros(m, n);
    for i = 1:m
        for j = 1:n
            if A(i, j) ~= 0
                B(i, j) = fcn(A(i, j));
            end
        end
    end
    T = sparse(B);
end
