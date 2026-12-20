function validateattributes(a, classes, attributes)
%VALIDATEATTRIBUTES Validate array attributes.
%   VALIDATEATTRIBUTES(A,CLASSES,ATTRIBUTES) validates that A belongs to one
%   of the CLASSES and satisfies every entry of ATTRIBUTES.  An error is
%   raised (MATLAB-style message) when a check fails.
%
%   Supported CLASSES entries: exact class names, 'numeric', 'float',
%   'integer'.  Supported ATTRIBUTES entries: '2d', '3d', 'scalar',
%   'vector', 'row', 'column', 'nonempty', 'nonnan', 'finite', 'real',
%   'positive', 'negative', 'nonpositive', 'nonnegative', 'nonzero',
%   'integer', {'size',SZ}, and the comparison pairs {'>',V}, {'>=',V},
%   {'<',V}, {'<=',V}, {'==',V}, {'~=',V}.
%
%   Clean-room implementation of the documented semantics.  Documented
%   gaps: CLASSES and ATTRIBUTES must be cell arrays, and the optional
%   argument-name/index arguments are not supported (file functions cannot
%   dispatch on a variable input count).

    if ~strcmp(class(classes), 'cell')
        error('MATLAB:validateattributes:invalidClassList', 'Class list must be a cell array of character vectors.');
    end
    if ~strcmp(class(attributes), 'cell')
        error('MATLAB:validateattributes:invalidAttributeList', 'Attribute list must be a cell array.');
    end

    ca = class(a);
    ncls = numel(classes);
    if ncls == 0
        error('MATLAB:validateattributes:invalidClassList', 'Class list must not be empty.');
    end

    clsOk = false;
    c = '';
    for k = 1:ncls
        c = char(classes(k));
        if strcmp(c, ca)
            clsOk = true;
        elseif strcmp(c, 'numeric')
            if strcmp(ca, 'double') || strcmp(ca, 'single') || strncmpi(ca, 'int', 3) || strncmpi(ca, 'uint', 4)
                clsOk = true;
            end
        elseif strcmp(c, 'float')
            if strcmp(ca, 'double') || strcmp(ca, 'single')
                clsOk = true;
            end
        elseif strcmp(c, 'integer')
            if strncmpi(ca, 'int', 3) || strncmpi(ca, 'uint', 4)
                clsOk = true;
            end
        end
    end
    if ~clsOk
        error('MATLAB:invalidType', 'Input must have one of the required classes.');
    end

    na = numel(attributes);
    dims = size(a);
    nd = numel(dims);
    nel = numel(a);

    k = 1;
    tok = '';
    raw = 0;
    while k <= na
        raw = cell2mat(attributes(k));
        if isnumeric(raw)
            error('MATLAB:validateattributes:invalidAttribute', 'Numeric attributes must follow a comparison operator.');
        end
        tok = char(raw);

        if strcmp(tok, '2d')
            if nd ~= 2
                error('MATLAB:expected2D', 'Input must be two-dimensional.');
            end
        elseif strcmp(tok, '3d')
            if nd ~= 3
                error('MATLAB:expected3D', 'Input must be three-dimensional.');
            end
        elseif strcmp(tok, 'scalar')
            if nel ~= 1
                error('MATLAB:expectedScalar', 'Input must be a scalar.');
            end
        elseif strcmp(tok, 'vector')
            vok = false;
            if nd == 2
                if dims(1) == 1 || dims(2) == 1
                    vok = true;
                end
            end
            if ~vok
                error('MATLAB:expectedVector', 'Input must be a vector.');
            end
        elseif strcmp(tok, 'row')
            vok = false;
            if nd == 2
                if dims(1) == 1
                    vok = true;
                end
            end
            if ~vok
                error('MATLAB:expectedRow', 'Input must be a row vector.');
            end
        elseif strcmp(tok, 'column')
            vok = false;
            if nd == 2
                if dims(2) == 1
                    vok = true;
                end
            end
            if ~vok
                error('MATLAB:expectedColumn', 'Input must be a column vector.');
            end
        elseif strcmp(tok, 'nonempty')
            if nel == 0
                error('MATLAB:expectedNonempty', 'Input must be nonempty.');
            end
        elseif strcmp(tok, 'nonnan')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if isnan(v)
                    error('MATLAB:expectedNonNaN', 'Input must not contain NaN.');
                end
            end
        elseif strcmp(tok, 'finite')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if isnan(v) || v == Inf || v == -Inf
                    error('MATLAB:expectedFinite', 'Input must be finite.');
                end
            end
        elseif strcmp(tok, 'real')
            if ~isreal(a)
                error('MATLAB:expectedReal', 'Input must be real.');
            end
        elseif strcmp(tok, 'positive')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if ~(v > 0)
                    error('MATLAB:notGreater', 'Input must contain only values > 0.');
                end
            end
        elseif strcmp(tok, 'negative')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if ~(v < 0)
                    error('MATLAB:notLess', 'Input must contain only values < 0.');
                end
            end
        elseif strcmp(tok, 'nonpositive')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if ~(v <= 0)
                    error('MATLAB:notLessEqual', 'Input must contain only values <= 0.');
                end
            end
        elseif strcmp(tok, 'nonnegative')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if ~(v >= 0)
                    error('MATLAB:notGreaterEqual', 'Input must contain only values >= 0.');
                end
            end
        elseif strcmp(tok, 'nonzero')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if v == 0
                    error('MATLAB:expectedNonzero', 'Input must contain only nonzero values.');
                end
            end
        elseif strcmp(tok, 'integer')
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                if ~(v == floor(v))
                    error('MATLAB:expectedInteger', 'Input must contain only integer values.');
                end
            end
        elseif strcmp(tok, 'size')
            k = k + 1;
            if k > na
                error('MATLAB:validateattributes:invalidAttribute', 'size requires a size vector.');
            end
            sz = cell2mat(attributes(k));
            if numel(sz) ~= nd
                error('MATLAB:incorrectSize', 'Input has the wrong size.');
            end
            szOk = true;
            for j = 1:nd
                if dims(j) ~= sz(j)
                    szOk = false;
                end
            end
            if ~szOk
                error('MATLAB:incorrectSize', 'Input has the wrong size.');
            end
        elseif strcmp(tok, '>') || strcmp(tok, '>=') || strcmp(tok, '<') || strcmp(tok, '<=') || strcmp(tok, '==') || strcmp(tok, '~=')
            k = k + 1;
            if k > na
                error('MATLAB:validateattributes:invalidAttribute', 'Comparison operators require a scalar operand.');
            end
            lim = cell2mat(attributes(k));
            for j = 1:nel
                v = a;
                if nel > 1
                    v = a(j);
                end
                good = true;
                if strcmp(tok, '>') && ~(v > lim)
                    good = false;
                elseif strcmp(tok, '>=') && ~(v >= lim)
                    good = false;
                elseif strcmp(tok, '<') && ~(v < lim)
                    good = false;
                elseif strcmp(tok, '<=') && ~(v <= lim)
                    good = false;
                elseif strcmp(tok, '==') && ~(v == lim)
                    good = false;
                elseif strcmp(tok, '~=') && ~(v ~= lim)
                    good = false;
                end
                if ~good
                    error('MATLAB:notGreater', 'Input values do not satisfy the requested comparison.');
                end
            end
        else
            error('MATLAB:validateattributes:invalidAttribute', 'Unsupported attribute.');
        end
        k = k + 1;
    end
end
