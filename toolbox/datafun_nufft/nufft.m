function X = nufft(y, t, f)
%NUFFT Nonuniform discrete Fourier transform (direct evaluation).
%   The transform runs along the first non-singleton dimension of Y:
%   X(k) = sum(Y .* exp(-2i*pi*T*f(k)), dim).  The default frequency grid
%   is f = (0:N-1)/N with N = size(Y,dim).
if nargin < 1
    error('MATLAB:nufft:notEnoughInputs', 'Not enough input arguments.');
end
sz = size(y);
if numel(sz) > 2
    error('MATLAB:nufft:nufftSamplePointsMismatch', 'Sample points must match the operating dimension of the first input.');
end
if sz(1) == 1
    n = sz(2);
    isrowvec = true;
else
    n = sz(1);
    isrowvec = false;
end
if nargin < 2
    t = 0:(n-1);
end
if numel(t) ~= n
    error('MATLAB:nufft:nufftSamplePointsMismatch', 'Sample points must match the operating dimension of the first input.');
end
if numel(t) == 1
    tv = t;
else
    tv = t(:);
end
if nargin < 3
    fv = (0:(n-1)) / n;
else
    if isempty(f)
        fv = (0:(n-1)) / n;
    else
        if numel(f) == 1
            fv = f;
        else
            fv = f(:);
        end
    end
end
m = numel(fv);
if isrowvec
    if n == 1
        yv = y;
    else
        yv = y(:);
    end
    if m == 1
        Xv = sum(yv .* exp(-2i*pi*tv*fv));
    else
        Xv = complex(zeros(m, 1));
        for k = 1:m
            Xv(k) = sum(yv .* exp(-2i*pi*tv*fv(k)));
        end
    end
    if m == 1
        X = Xv;
    else
        X = reshape(Xv, 1, m);
    end
else
    E = exp(-2i*pi*(fv * tv'));
    X = E * y;
end
end
