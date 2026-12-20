function L = ichol(A, opts)
%ICHOL Incomplete Cholesky factorization of a sparse symmetric matrix.
%   L = ICHOL(A) computes the incomplete Cholesky factorization with
%   zero fill-in of the sparse symmetric positive definite matrix A, i.e.
%   the lower triangular L with the nonzero pattern of TRIL(A) such that
%   L*L' matches A on that pattern.
%   L = ICHOL(A,OPTS) uses the options structure with the fields
%      type      'nofill' (default) or 'ict' (drop tolerance fill-in)
%      droptol   drop tolerance for 'ict' (default 0, keep everything)
%      michol    'off' (default) or 'on' (modified IC: the dropped fill is
%                compensated on the diagonal)
%      diagcomp  nonnegative shift added to the diagonal in units of
%                DIAG(DIAG(A)) before the factorization (default 0)
%
%   Algorithm (clean-room): the incomplete Cholesky factorization with the
%   pattern of A for the 'nofill' case and with dropping for 'ict', as
%   described in Y. Saad, "Iterative Methods for Sparse Linear Systems",
%   2nd ed., SIAM 2003, section 10.3 (IC(0) and ICT(TAU)), with the
%   diagonal shift of section 10.3.2.  The options structure and the
%   measured default values were taken from the R2026a black-box behaviour.
%   No MathWorks sources were consulted.
%
%   See also ILU, CHOL, EQUILIBRATE.

arguments
    A
    opts = []
end

if ~issparse(A)
    error('MATLAB:ichol:FirstArgNotSparse', 'First argument must be sparse.');
end
[m, n] = size(A);
if m ~= n
    error('MATLAB:square', 'Matrix must be square.');
end
typ = 'nofill';
droptol = 0;
michol = 0;
diagcomp = 0;
if ~isempty(opts)
    if isfield(opts, 'type')
        typ = opts.type;
        if ~strcmp(typ, 'nofill') && ~strcmp(typ, 'ict')
            error('MATLAB:ichol:StructTypeNotString', 'type field must be ''nofill'' or ''ict''.');
        end
    end
    if isfield(opts, 'droptol')
        droptol = opts.droptol;
        if droptol < 0
            error('MATLAB:ichol:StructDropTolNeg', 'Drop tolerance must be nonnegative.');
        end
    end
    if isfield(opts, 'michol')
        if strcmp(opts.michol, 'on')
            michol = 1;
        end
    end
    if isfield(opts, 'diagcomp')
        diagcomp = opts.diagcomp;
        if diagcomp < 0
            error('MATLAB:ichol:StructDiagCompNeg', 'Diagonal compensation must be nonnegative.');
        end
    end
end

if n == 0
    L = sparse(0, 0);
    return;
end
B = full(A);
if diagcomp > 0
    d = 1;
    while d <= n
        B(d, d) = B(d, d) + diagcomp * B(d, d);
        d = d + 1;
    end
end
S = B;
% Only the lower triangle (including the diagonal) takes part.
i = 1;
while i <= n
    j = i + 1;
    while j <= n
        S(i, j) = 0;
        j = j + 1;
    end
    i = i + 1;
end

L = zeros(n, n);
j = 1;
while j <= n
    % Column j: w = S(:,j) - L(:,1:j-1) * L(j,1:j-1)'.
    w = S(:, j);
    k = 1;
    while k < j
        if L(j, k) ~= 0
            w = w - L(:, k) * L(j, k);
        end
        k = k + 1;
    end
    if strcmp(typ, 'ict') && droptol > 0
        % Drop the fill entries that are small relative to the pivot.
        i = j + 1;
        while i <= n
            if abs(w(i)) <= droptol * abs(w(j))
                if michol == 1
                    w(j) = w(j) - abs(w(i));
                end
                w(i) = 0;
            end
            i = i + 1;
        end
    elseif strcmp(typ, 'nofill')
        i = j + 1;
        while i <= n
            if S(i, j) == 0
                w(i) = 0;
            end
            i = i + 1;
        end
    end
    if w(j) <= 0
        error('MATLAB:ichol:Breakdown', 'Pivot is not positive.');
    end
    L(j, j) = sqrt(w(j));
    i = j + 1;
    while i <= n
        if w(i) ~= 0
            L(i, j) = w(i) / L(j, j);
        end
        i = i + 1;
    end
    j = j + 1;
end

end
