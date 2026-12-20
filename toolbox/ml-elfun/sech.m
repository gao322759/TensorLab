function y = sech(x)
%SECH Hyperbolic secant.
%   Y = SECH(X) = 1/COSH(X). SECH(0) = 1.
%
%   Algorithm (clean-room): direct reciprocal of COSH; complex inputs whose
%   COSH overflows are repaired to R2026a behaviour (see comments).
%   Definition per Abramowitz & Stegun 4.5.3. No MathWorks sources were consulted.
%
%   See also COSH, ASECH, SEC.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    c = cosh(x);
    y = 1 ./ c;
    if ~isreal(c)
        % 临时绕行·非根治：复数求逆 1/(a+bi) 在当前内核上不缩放——分母 a^2+b^2
        % 一上溢就得 0、分量为 Inf 就得 NaN；R2026a 分别给亚正规值与 0
        % （探针 a01-a05 / h26 实测，属 L2 复数除法缺陷，已登记）。
        % 这里只修被 COSH 溢出/求逆上溢污染的那部分元素；复数求逆修好后可撤。
        a = real(c);
        b = imag(c);
        over = (abs(a) == Inf) | (abs(b) == Inf);
        m = max(abs(a), abs(b));
        s = 1 ./ m;
        u = a .* s;
        v = b .* s;
        d = u .* u + v .* v;
        ur = (u .* s) ./ d;
        ui = -(v .* s) ./ d;
        under = (real(y) == 0) & (imag(y) == 0) & ~over & ~isnan(m);
        % 只对非空掩码赋值：当前内核在「空逻辑掩码 + 复数标量」上的 A(I)=B 会报错
        % （探针 tl_mask_probe.m k01-k09），加 any(any()) 守卫即规避。
        if any(any(over))
            y(over) = 0;
        end
        if any(any(under))
            y(under) = ur(under) + 1i .* ui(under);
        end
    end
end
