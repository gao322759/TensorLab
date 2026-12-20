function y = freqspace(n)
%FREQSPACE Frequency vector for frequency response plots.
%   Y = FREQSPACE(N) returns FLOOR(N/2)+1 equally spaced frequencies over
%   [0, 1]: Y = (0:floor(N/2))*2/N. For even N the vector ends at 1; for
%   odd N it ends at 1-1/N.
%
%   Algorithm (clean-room): definition from public MATLAB documentation of
%   the frequency-grid semantics. No MathWorks sources were consulted.
%
%   See also FREQZ, PWELCH.

    if isnumeric(n) && isscalar(n) && isreal(n) && n == floor(n) && n < 1
        y = zeros(1, 0);
        return;
    end

    k = 0 : floor(n / 2);
    step = 2 / n;
    y = step .* k;
end
