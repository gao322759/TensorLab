function varargout = kde(varargin)
%KDE Kernel density estimate for univariate sample data.
%   [f,xf] = kde(a) returns the estimated probability density f at the
%   evaluation points xf.  [f,xf,bw] = kde(a) also returns the bandwidth.
%   Name-value options: Bandwidth, EvaluationPoints, Kernel, NumPoints,
%   ProbabilityFcn, Weight.  Support other than 'unbounded' and the
%   data-driven 'plug-in' bandwidth are gaps in this build.
if nargin < 1
    error('MATLAB:minrhs', 'Not enough input arguments.');
end
a = varargin{1};
if ~isnumeric(a) || ~isreal(a)
    error('MATLAB:validators:mustBeFloat', 'Value must be a floating-point array.');
end
a = a(:);
n = numel(a);
num_points = 100;
bandwidth = [];
kernel = 'normal';
prob = 'pdf';
eval_points = [];
weights = ones(n, 1);
i = 2;
while i <= nargin
    name = varargin{i};
    if ~(ischar(name) || isstring(name))
        error('MATLAB:kde:InvalidName', 'Name must be a character vector or string.');
    end
    if i + 1 > nargin
        error('MATLAB:kde:InvalidNameValue', 'Name-value arguments must come in pairs.');
    end
    v = varargin{i + 1};
    if strcmp(char(name), 'Bandwidth')
        if isnumeric(v)
            if ~isscalar(v) || v <= 0
                error('MATLAB:expectedPositive', 'Bandwidth must be positive.');
            end
            bandwidth = double(v);
        else
            mode = char(v);
            if strcmp(mode, 'normal-approx')
                bandwidth = [];
            elseif strcmp(mode, 'plug-in')
                error('MATLAB:kde:UnsupportedBandwidth', 'The plug-in bandwidth is not supported in this build.');
            else
                error('MATLAB:kde:InvalidBandwidth', 'Unrecognized bandwidth option.');
            end
        end
    elseif strcmp(char(name), 'NumPoints')
        if ~isnumeric(v) || ~isscalar(v) || v <= 0 || v ~= round(v)
            error('MATLAB:validators:mustBePositive', 'NumPoints must be a positive integer.');
        end
        num_points = double(v);
    elseif strcmp(char(name), 'EvaluationPoints')
        eval_points = double(v(:)');
    elseif strcmp(char(name), 'Kernel')
        if ischar(v) || isstring(v)
            kernel = char(v);
            if ~(strcmp(kernel, 'normal') || strcmp(kernel, 'box') || strcmp(kernel, 'triangle') || strcmp(kernel, 'parabolic'))
                error('MATLAB:kde:InvalidKernel', 'Unrecognized kernel type.');
            end
        else
            kernel = v;
        end
    elseif strcmp(char(name), 'ProbabilityFcn')
        prob = char(v);
        if ~(strcmp(prob, 'pdf') || strcmp(prob, 'cdf'))
            error('MATLAB:kde:InvalidProbabilityFcn', 'ProbabilityFcn must be pdf or cdf.');
        end
    elseif strcmp(char(name), 'Weight')
        if numel(v) ~= n
            error('MATLAB:kde:WeightSize', 'Observation weights and the sample data must contain the same number of elements.');
        end
        weights = double(v(:));
    elseif strcmp(char(name), 'Support')
        if ~(ischar(v) || isstring(v)) || ~strcmp(char(v), 'unbounded')
            error('MATLAB:kde:UnsupportedSupport', 'Only the unbounded support is supported in this build.');
        end
    else
        error('MATLAB:kde:InvalidName', 'Unrecognized name.');
    end
    i = i + 2;
end

if numel(a) == 0
    error('MATLAB:kde:EmptyData', 'Sample data must not be empty.');
end

% Normal-approximation bandwidth with a robust (MAD) scale.  The leading
% constant 1.570383752 = (4/3)^(1/5) * 1.4826 was recovered by black-box
% comparison with R2026a over many sample sizes.
if isempty(bandwidth)
    med = median(a);
    mad_value = median(abs(a - med));
    if mad_value > 0
        bandwidth = 1.570383752 * (n ^ (-0.2)) * mad_value;
    else
        bandwidth = 1;
    end
end

if isempty(eval_points)
    % The default evaluation grid extends 3*kernel-half-widths past the data.
    % Compact kernels use their support radius in bandwidth units.
    if ischar(kernel)
        if strcmp(kernel, 'box')
            extent = sqrt(3);
        elseif strcmp(kernel, 'triangle')
            extent = sqrt(6);
        elseif strcmp(kernel, 'parabolic')
            extent = sqrt(5);
        else
            extent = 3;
        end
    else
        extent = 3;
    end
    half = extent * bandwidth;
    xf = linspace(min(a) - half, max(a) + half, num_points);
else
    xf = eval_points;
end

w = weights / sum(weights);
m = numel(xf);
f = zeros(1, m);
for k = 1:m
    u = (xf(k) - a) / bandwidth;
    if strcmp(prob, 'cdf')
        z = u / sqrt(2);
        cdfv = zeros(numel(z), 1);
        for j = 1:numel(z)
            if z(j) > 0
                cdfv(j) = 1 - 0.5 * erfc(z(j));
            else
                cdfv(j) = 0.5 * erfc(-z(j));
            end
        end
        f(k) = sum(w .* cdfv);
    elseif ischar(kernel)
        if strcmp(kernel, 'normal')
            kv = exp(-0.5 * u .* u) / sqrt(2 * pi);
        elseif strcmp(kernel, 'box')
            kv = (1 / (2 * sqrt(3))) * double(abs(u) <= sqrt(3));
        elseif strcmp(kernel, 'triangle')
            kv = (1 / sqrt(6)) * (1 - abs(u) / sqrt(6)) .* double(abs(u) <= sqrt(6));
        else
            kv = (3 / (4 * sqrt(5))) * (1 - u .* u / 5) .* double(abs(u) <= sqrt(5));
        end
        f(k) = sum(w .* kv) / bandwidth;
    else
        f(k) = sum(w .* kernel(u)) / bandwidth;
    end
end

if nargout > 0
    varargout{1} = f;
end
if nargout > 1
    varargout{2} = xf;
end
if nargout > 2
    varargout{3} = bandwidth;
end
end
