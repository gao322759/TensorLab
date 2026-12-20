% t5_mechanism_facts.m -- Phase A: measure ENVIRONMENT FACTS only (no imnoise output touched).
% Purpose: establish (1) im2double(int16) mapping, (2) changeClass('int16',b) mapping.
% These are single-value facts needed to STATE the mechanism; they are NOT the model
% and do not look at any imnoise output. Model + predictor are pre-registered separately
% (MECHANISM-PREREGISTRATION-R1.md) BEFORE the validation run (t6).
fprintf('T5 begin\n');
fprintf('T5 version=%s computer=%s\n', version, computer);
fprintf('T5 rng_default_generator=%s\n', rng().Type);

vals = int16([0 1 9 42 1000 12345 32767 -1 -32768]);
% --- fact 1: im2double(int16) ---
for k = 1:numel(vals)
    try
        d = im2double(vals(k));
        fprintf('T5 IMD2 i16=%d d=%.17g pred_((x+32768)/65535)=%.17g eq=%d\n', ...
            double(vals(k)), d, (double(vals(k))+32768)/65535, ...
            double(d == (double(vals(k))+32768)/65535));
    catch e
        fprintf('T5 IMD2 i16=%d ERR id=%s\n', double(vals(k)), e.identifier);
    end
end
% --- lambda / p_high (analytic, no rand) ---
for k = 1:numel(vals)
    d = im2double(vals(k));
    fprintf('T5 LAM i16=%d lam=%.17g p_high_analytic=%.17g\n', double(vals(k)), d, 1-exp(-d));
end

% --- fact 2: changeClass('int16', b) and im2int16(b) ---
bs = [0 1 2 3 0.4 1.0];
for k = 1:numel(bs)
    b = bs(k);
    try
        c = images.internal.changeClass('int16', b);
        fprintf('T5 CC b=%.17g -> class=%s val=%d\n', b, class(c), double(c));
    catch e
        fprintf('T5 CC b=%.17g ERR id=%s\n', b, e.identifier);
    end
    try
        c2 = im2int16(b);
        fprintf('T5 I2I16 b=%.17g -> class=%s val=%d\n', b, class(c2), double(c2));
    catch e
        fprintf('T5 I2I16 b=%.17g ERR id=%s\n', b, e.identifier);
    end
end

% --- fact 3: confirm dead guard claim (imnoise.m:67 checks isa(a,'int16') AFTER im2double) ---
% We do NOT call imnoise here; just record that a=im2double(int16) is double, so the guard is unreachable.
a0 = im2double(int16(1000));
fprintf('T5 GUARD class_after_im2double=%s isa_int16=%d => badClassForPoisson guard unreachable\n', ...
    class(a0), isa(a0,'int16'));

fprintf('T5 DONE\n');
