function y = cplxpair(x, tol)
%CPLXPAIR Sort complex numbers into complex conjugate pairs.
%   Y = CPLXPAIR(X) sorts the elements of X so that complex conjugate
%   pairs are adjacent, the member with negative imaginary part comes
%   first, and each pair sits before all purely real elements; real
%   elements keep ascending order at the end. An unpaired complex value
%   raises an error.
%
%   Y = CPLXPAIR(X, TOL) uses TOL as the pairing tolerance.
%
%   Algorithm (clean-room): definition from the public MATLAB
%   documentation of CPLXPAIR semantics. No MathWorks sources were
%   consulted.
%
%   See also SORT, CONJ.
%
%   NOTE: RunMat VM limitations drive two implementation choices here —
%   break/continue nested 2+ if-levels deep mis-jumps, and 1x1 buffers
%   cannot be indexed with variable subscripts (they collapse to
%   scalars). The loops below therefore use plain while/if nesting and
%   every accumulator buffer is padded to at least 2 elements.

    arguments
        x
        tol = 1e-12
    end

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:cplxpair:mustBeFloat', 'Input must be double or single.');
    end
    if ~isvector(x)
        error('MATLAB:cplxpair:mustBeVector', 'Input must be a vector.');
    end

    % Scalar input: real passes through, complex is an unpaired pair.
    if numel(x) == 1
        if imag(x) ~= 0
            error('MATLAB:cplxpair:ComplexValuesPaired', ...
                'Complex values must occur in complex conjugate pairs.');
        end
        y = x;
        return;
    end

    wasCol = size(x, 1) > size(x, 2);
    x = x(:).';
    n = numel(x);

    % Split into complex candidates and real values.
    ci = find(imag(x) ~= 0);
    ri = find(imag(x) == 0);
    m = numel(ci);
    nr = numel(ri);

    if m == 1
        error('MATLAB:cplxpair:ComplexValuesPaired', ...
            'Complex values must occur in complex conjugate pairs.');
    end

    % Pair each complex value with its conjugate.
    xc = x(ci);
    used = zeros(1, m);
    pairs = zeros(1, m);
    np = 0;
    i = 1;
    while i <= m
        found = 0;
        if used(i) == 0
            j = i + 1;
            while j <= m && found == 0
                if used(j) == 0
                    if abs(xc(i) - conj(xc(j))) <= tol * max(1, abs(xc(i)))
                        % Order within pair: negative imaginary part first.
                        if imag(xc(i)) < 0
                            pairs(np+1) = i;
                            pairs(np+2) = j;
                        else
                            pairs(np+1) = j;
                            pairs(np+2) = i;
                        end
                        np = np + 2;
                        used(i) = 1;
                        used(j) = 1;
                        found = 1;
                    end
                end
                j = j + 1;
            end
            if found == 0
                error('MATLAB:cplxpair:ComplexValuesPaired', ...
                    'Complex values must occur in complex conjugate pairs.');
            end
        end
        i = i + 1;
    end

    % Order pairs ascending by real part (insertion on pair basis).
    nPairs = np / 2;
    order = [1:nPairs, -1];
    re = zeros(1, nPairs + 1);
    for p = 1:nPairs
        re(p) = real(xc(pairs(2*p-1)));
    end
    for p = 2:nPairs
        key = order(p);
        q = p - 1;
        while q >= 1 && re(order(q)) > re(key)
            order(q+1) = order(q);
            q = q - 1;
        end
        order(q+1) = key;
    end

    % Assemble: pairs first, then real values ascending.
    ybuf = zeros(1, n + 1);
    k = 1;
    for p = 1:nPairs
        ybuf(k)   = xc(pairs(2*order(p)-1));
        ybuf(k+1) = xc(pairs(2*order(p)));
        k = k + 2;
    end
    if nr >= 2
        rs = sort(x(ri));
        for t = 1:nr
            ybuf(k) = rs(t);
            k = k + 1;
        end
    end
    if nr == 1
        ybuf(k) = x(ri);
        k = k + 1;
    end

    y = ybuf(1, 1:n);
    if wasCol
        y = y.';
    end
end
