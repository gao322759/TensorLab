function J = imnoise(I, type, a, b)
%IMNOISE Add noise to an intensity image.
%   J = IMNOISE(I,'gaussian',M,V)   additive Gaussian noise (default M=0, V=0.01).
%   J = IMNOISE(I,'salt & pepper',D) impulse noise of density D (default 0.05).
%   J = IMNOISE(I,'speckle',V)       multiplicative uniform noise (default V=0.05).
%   J = IMNOISE(I,'localvar',V)      additive zero-mean Gaussian noise with pixel-wise
%                                    variance V (required; must match size(I)).
%
%   Validation order (aligned with MATLAB R2026a, measured):
%     1) input image class -> 'MATLAB:imnoise:invalidType'
%     2) noise type        -> 'images:imnoise:unknownNoiseType'
%     3) variance sign     -> 'images:imnoise:invalidVariance'
%     4) noise density     -> 'images:imnoise:invalidNoiseDensity'
%     5) localvar V        -> 'images:imnoise:toofewLocalVarInputs' (not passed)
%                             'images:imnoise:invalidLocalVarianceValueAndSize'
%   Integer images are processed in the normalised [0,1] domain and mapped back
%   to the input class afterwards (MATLAB scales uint8 by 1/255 and uint16,
%   int16 by 1/65535).
    arguments
        I
        type = 'gaussian'
        a double = 0
        b double = 0.01
    end

    % 1) input image class whitelist
    if ~(isa(I, 'double') || isa(I, 'single') || isa(I, 'uint8') || ...
         isa(I, 'uint16') || isa(I, 'int16'))
        error('MATLAB:imnoise:invalidType', ...
              'Expected input number 1, I, to be one of these types: uint8, uint16, int16, single, double.');
    end

    % 2) noise type whitelist (case-insensitive)
    if ~ischar(type)
        error('images:imnoise:unknownNoiseType', 'Unrecognized noise type.');
    end
    is_gaussian = strcmpi(type, 'gaussian');
    is_speckle  = strcmpi(type, 'speckle');
    is_localvar = strcmpi(type, 'localvar');
    is_sp       = strcmpi(type, 'salt & pepper');
    if ~(is_gaussian || is_speckle || is_localvar || is_sp)
        error('images:imnoise:unknownNoiseType', ['Unrecognized noise type: ''' type '''.']);
    end

    % 3) variance must be nonnegative (gaussian and speckle only; salt & pepper
    %    does not use b)
    if (is_gaussian || is_speckle) && b < 0
        error('images:imnoise:invalidVariance', 'Variance must be nonnegative.');
    end

    % integer classes: work in the normalised [0,1] domain
    srcClass = class(I);
    if strcmp(srcClass, 'uint8')
        Icalc = double(I) / 255;
    elseif strcmp(srcClass, 'uint16')
        Icalc = double(I) / 65535;
    elseif strcmp(srcClass, 'int16')
        Icalc = (double(I) + 32768) / 65535;
    else
        Icalc = I;
    end

    sz = size(Icalc);
    if is_speckle
        % MATLAB: J = I + I.*n with n ~ U(-sqrt(3v), +sqrt(3v)), v = noise variance.
        % v is the third argument (default 0.05); an `arguments` constant default cannot
        % tell "not passed" from 0, so nargin answers only that question (as for salt & pepper).
        v = 0.05;
        if nargin >= 3
            v = a;
        end
        if numel(v) ~= 1 || ~(v >= 0)
            error('images:imnoise:invalidVariance', 'Variance must be a nonnegative scalar.');
        end
        J = Icalc + Icalc .* (sqrt(3 * v) * (2 * rand(sz) - 1));
    elseif is_localvar
        % MATLAB: J = I + n with n ~ N(0,V) independently at every pixel; V is the third
        % argument and must be a real, finite, nonnegative matrix with the SAME size as I
        % (a scalar / vector / NaN / Inf / negative V is rejected with one identifier).
        % An `arguments` block has one static signature, so it cannot make an argument
        % required for only one noise type; nargin answers that single question
        % (3rd use, with its own reason: nothing else can tell "not passed" apart).
        if nargin < 3
            error('images:imnoise:toofewLocalVarInputs', ...
                  'Not enough input arguments.');
        end
        if ~isequal(size(a), sz) || ~all(a(:) >= 0) || ~all(a(:) < Inf)
            error('images:imnoise:invalidLocalVarianceValueAndSize', ...
                  'Local variance must be a nonnegative real matrix the same size as I.');
        end
        J = Icalc + sqrt(a) .* randn(sz);
    elseif is_gaussian
        J = Icalc + a + sqrt(b) * randn(sz);
    else
        % salt & pepper
        % `a`'s constant default cannot express "third arg not passed"; nargin is
        % the only primitive for that, used here only (params stay in `arguments`).
        d = 0.05;
        if nargin >= 3
            d = a;
        end
        % 4) noise density must be within [0,1]
        if d < 0 || d > 1
            error('images:imnoise:invalidNoiseDensity', ...
                  'Noise density must be a scalar between 0 and 1 (inclusive).');
        end
        J = Icalc;
        for i = 1:sz(1)
            for j = 1:sz(2)
                r = rand();
                if r < d / 2
                    J(i, j) = 0;
                end
                if r > 1 - d / 2
                    J(i, j) = 1;
                end
            end
        end
    end

    % clamp to [0,1]
    for i = 1:sz(1)
        for j = 1:sz(2)
            v = J(i, j);
            if v < 0
                v = 0;
            end
            if v > 1
                v = 1;
            end
            J(i, j) = v;
        end
    end

    % map back to the input class
    if strcmp(srcClass, 'uint8')
        J = uint8(round(J * 255));
    elseif strcmp(srcClass, 'uint16')
        J = uint16(round(J * 65535));
    elseif strcmp(srcClass, 'int16')
        J = int16(round(J * 65535) - 32768);
    end
end
