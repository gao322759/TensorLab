function varargout = trenddecomp(varargin)
%TRENDDECOMP Find trends in data using singular spectrum analysis (SSA).
%   LT = trenddecomp(A) returns the long-term trend.
%   [LT,ST,R] = trenddecomp(A) also returns the seasonal trend ST and the
%   remainder R.  LT = trenddecomp(A,'ssa',lag) sets the SSA window length
%   (default floor(numel(A)/2)).  The 'stl' method is a gap in this build.
if nargin < 1
    error('MATLAB:minrhs', 'Not enough input arguments.');
end
A = varargin{1};
if ~isnumeric(A) || ~isreal(A) || ~isvector(A)
    error('MATLAB:trenddecomp:InvalidFirstInput', 'The first input must be a real double or single vector.');
end
x = A(:);
N = numel(x);
lag = [];
num_seasonal = 1;
i = 2;
while i <= nargin
    v = varargin{i};
    if ischar(v) || isstring(v)
        name = char(v);
        if strcmp(name, 'ssa')
            if i + 1 <= nargin && isnumeric(varargin{i + 1})
                lag = double(varargin{i + 1});
                i = i + 1;
            end
        elseif strcmp(name, 'stl')
            error('MATLAB:trenddecomp:UnsupportedMethod', 'The stl method is not supported in this build.');
        elseif strcmp(name, 'NumSeasonal')
            if i + 1 > nargin
                error('MATLAB:trenddecomp:IncorrectNumInputs', 'Incorrect number of inputs.');
            end
            num_seasonal = double(varargin{i + 1});
            i = i + 1;
        else
            error('MATLAB:trenddecomp:IncorrectNumInputs', 'Incorrect number of inputs.');
        end
    else
        error('MATLAB:trenddecomp:IncorrectNumInputs', 'Incorrect number of inputs.');
    end
    i = i + 1;
end
if N < 6
    error('MATLAB:trenddecomp:InvalidFirstInput', 'The first input must have at least 6 elements when using the ssa method.');
end
if isempty(lag)
    lag = floor(N / 2);
end
if lag < 2 || lag > N - 1
    error('MATLAB:trenddecomp:InvalidLag', 'The lag must be a scalar between 2 and numel(A)-1.');
end
L = lag;
K = N - L + 1;
xr = x';
X = zeros(L, K);
for r = 1:L
    X(r, :) = xr(r:r + K - 1);
end
C = X' * X;
C = (C + C') / 2;
[V, D] = eig(C);
[dvals, order] = sort(diag(D), 'descend');
V = V(:, order);

% Long-term trend: first elementary reconstructed component.
lt = zeros(N, 1);
Y = X * (V(:, 1) * V(:, 1)');
for k = 1:N
    s = 0;
    cnt = 0;
    for ii = max(1, k - K + 1):min(L, k)
        s = s + Y(ii, k - ii + 1);
        cnt = cnt + 1;
    end
    lt(k) = s / cnt;
end

% Seasonal components: the first takes the (2,3) pair; later components
% follow the R2026a grouping observed by black-box probing.
st = zeros(N, num_seasonal);
for comp = 1:num_seasonal
    if comp == 1
        first_col = 2;
        last_col = 3;
    else
        first_col = 2 * comp;
        last_col = 2 * comp;
    end
    P = zeros(K, K);
    for c = first_col:last_col
        if c <= size(V, 2)
            P = P + V(:, c) * V(:, c)';
        end
    end
    Y = X * P;
    for k = 1:N
        s = 0;
        cnt = 0;
        for ii = max(1, k - K + 1):min(L, k)
            s = s + Y(ii, k - ii + 1);
            cnt = cnt + 1;
        end
        st(k, comp) = s / cnt;
    end
end

r = x - lt;
for comp = 1:num_seasonal
    r = r - st(:, comp);
end

if nargout > 0
    varargout{1} = lt;
end
if nargout > 1
    varargout{2} = st;
end
if nargout > 2
    varargout{3} = r;
end
end
