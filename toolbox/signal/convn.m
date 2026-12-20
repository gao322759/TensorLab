function c = convn(a, b, shape)
%CONVN 2-D convolution (N-D subset).
%   C = CONVN(A,B) returns the full 2-D convolution of A and B.
%   C = CONVN(A,B,'same') returns the central part, same size as A.
%   C = CONVN(A,B,'valid') returns the part computed without padding.
%
%   SHAPE is matched case-insensitively (MATLAB R2026a: 'SAME'/'Same' are
%   accepted; ' same', 'ab', '' and non-text inputs are rejected). The
%   rejection identifier and message are copied verbatim from MATLAB R2026a
%   (identifier reads 'convnc' — MATLAB's own spelling; kept as-is, not
%   tidied up). SHAPE is validated before the dimensionality check, matching
%   MATLAB's error priority for 3-D input with a bad SHAPE.
%
%   An EMPTY operand gives an all-zero result whose size depends on which
%   operand is empty and on SHAPE (measured on MATLAB R2026a; see
%   docs/review/2026-12-07-convn-empty-inputs.md):
%     - empty B            -> zeros(size(A)), for every SHAPE
%     - empty A, 'same'    -> zeros(size(A))
%     - empty A, 'full'    -> per dimension max(A+B-1, max(A,B))
%     - empty A, 'valid'   -> per dimension max(A-B+1, 0)
%
%   Direct summation (textbook definition). Higher-dimensional inputs are
%   rejected; this kernel build has no reliable RESHAPE inside functions.
    arguments
        a
        b
        shape = 'full'
    end
    if ~(strcmpi(shape, 'full') || strcmpi(shape, 'same') || strcmpi(shape, 'valid'))
        error('MATLAB:convnc:UnsupportedDataType', 'SHAPE 必须为 ''full''、''same'' 或 ''valid''。');
    end
    if size(a, 3) > 1 || size(b, 3) > 1
        error('convn:dims', 'convn currently supports 1-D and 2-D inputs');
    end
    ra = size(a, 1);
    ca = size(a, 2);
    rb = size(b, 1);
    cb = size(b, 2);

    if isempty(a) || isempty(b)
        if isempty(b)
            ro = ra;
            co = ca;
        elseif strcmpi(shape, 'full')
            ro = max(ra + rb - 1, max(ra, rb));
            co = max(ca + cb - 1, max(ca, cb));
        elseif strcmpi(shape, 'same')
            ro = ra;
            co = ca;
        else
            ro = max(ra - rb + 1, 0);
            co = max(ca - cb + 1, 0);
        end
        c = zeros(ro, co);
    else
        ro = ra + rb - 1;
        co = ca + cb - 1;

        full = zeros(ro, co);
        for i = 1:ra
            for j = 1:ca
                v = a(i, j);
                if v ~= 0
                    for k = 1:rb
                        for l = 1:cb
                            w = b(k, l);
                            if w ~= 0
                                full(i + k - 1, j + l - 1) = full(i + k - 1, j + l - 1) + v * w;
                            end
                        end
                    end
                end
            end
        end

        if strcmpi(shape, 'same')
            i0 = floor(rb / 2);
            j0 = floor(cb / 2);
            c = zeros(ra, ca);
            for i = 1:ra
                for j = 1:ca
                    c(i, j) = full(i + i0, j + j0);
                end
            end
        elseif strcmpi(shape, 'valid')
            rv = ro - 2 * (rb - 1);
            cv = co - 2 * (cb - 1);
            if rv < 1 || cv < 1
                error('convn:valid', 'valid convolution requires B no larger than A');
            end
            c = zeros(rv, cv);
            for i = 1:rv
                for j = 1:cv
                    c(i, j) = full(i + rb - 1, j + cb - 1);
                end
            end
        else
            c = full;
        end
    end
end
