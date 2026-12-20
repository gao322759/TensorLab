function X = nufftn(Y, t, f)
%NUFFTN N-dimensional nonuniform discrete Fourier transform.
%   X = nufftn(Y,T) uses the default frequency grid of max(size(Y)) points
%   per dimension; X is returned as a column vector with the first
%   dimension varying fastest.
if nargin < 1
    error('MATLAB:nufft:notEnoughInputs', 'Not enough input arguments.');
end
sz = size(Y);
nd = numel(sz);
if ~iscell(t)
    error('MATLAB:nufft:nufftnSamplePointsMismatch', 'Scattered sample points matrix must have one row per element of the first input.');
end
if numel(t) ~= nd
    error('MATLAB:nufft:nufftnSamplePointsMismatch', 'Sample points must match the size of the first input.');
end
coords = cell(1, nd);
for d = 1:nd
    tv = cell2mat(t(d));
    tv = tv(:);
    if numel(tv) ~= sz(d)
        error('MATLAB:nufft:nufftnSamplePointsMismatch', 'Sample points must match the size of the first input.');
    end
    coords{d} = tv;
end
M = zeros(1, nd);
use_default = (nargin < 3) || isempty(f);
if use_default
    mmax = max(sz);
    for d = 1:nd
        M(d) = mmax;
    end
else
    if ~iscell(f)
        error('MATLAB:nufft:nufftnSamplePointsMismatch', 'Frequency points must be given as a cell array.');
    end
    if numel(f) ~= nd
        error('MATLAB:nufft:nufftnSamplePointsMismatch', 'Frequency points must match the size of the first input.');
    end
    for d = 1:nd
        M(d) = numel(cell2mat(f(d)));
    end
end
freqs = cell(1, nd);
for d = 1:nd
    if use_default
        freqs{d} = (0:(M(d)-1)) / M(d);
    else
        fv = cell2mat(f(d));
        fv = fv(:).';
        freqs{d} = fv;
    end
end
A = Y;
cur = sz;
for d = 1:nd
    P = 1;
    if d > 1
        for e = 1:(d-1)
            P = P * M(e);
        end
    end
    Nd = cur(d);
    Q = 1;
    if d < nd
        for e = (d+1):nd
            Q = Q * cur(e);
        end
    end
    Md = M(d);
    Ar = reshape(A, P*Nd, Q);
    Ed = exp(-2i*pi*(coords{d} * freqs{d}));
    B = complex(zeros(P*Md, Q));
    for mm = 1:Md
        for nn = 1:Nd
            An = Ar(((nn-1)*P+1):(nn*P), :);
            B(((mm-1)*P+1):(mm*P), :) = B(((mm-1)*P+1):(mm*P), :) + Ed(nn,mm) * An;
        end
    end
    A = B;
    cur(d) = Md;
end
X = A(:);
end
