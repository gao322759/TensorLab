function newmap = brighten(map, beta)
%BRIGHTEN Brighten or darken a colormap.
%   NEWMAP = BRIGHTEN(MAP, BETA) adjusts the colormap MAP by the gamma
%   exponent implied by BETA: BETA > 0 uses MAP.^(1-BETA), BETA <= 0 uses
%   MAP.^(1/(1+BETA)). Values are clipped to [0, 1].
%
%   Documented gap: the single-argument form BRIGHTEN(BETA), which toggles the
%   brightness of the current figure, is not supported (no figures in the m
%   layer).

if nargin < 2
    error('MATLAB:brighten:notEnoughInputs', 'Not enough input arguments.');
end
if nargin > 2
    error('MATLAB:brighten:TooManyInputs', 'Too many input arguments.');
end

if beta > 0
    gamma = 1 - beta;
elseif beta == -1
    gamma = Inf;
else
    gamma = 1 / (1 + beta);
end

newmap = zeros(size(map, 1), size(map, 2));
for i = 1:size(map, 1)
    for j = 1:size(map, 2)
        value = map(i, j) ^ gamma;
        if value > 1
            value = 1;
        elseif value < 0
            value = 0;
        end
        newmap(i, j) = value;
    end
end
end
