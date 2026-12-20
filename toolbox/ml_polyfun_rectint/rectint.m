function a = rectint(A, B)
%RECTINT Rectangle intersection area.
%   A = RECTINT(A,B) returns the area of the intersection of the rectangles
%   specified by the 1-by-4 vectors [x y width height].  Matrices with one
%   rectangle per row are also supported and produce an M-by-N area matrix.
%
%   Clean-room implementation of the documented rectangle convention.

    da = size(A);
    db = size(B);
    if numel(da) ~= 2 || da(2) ~= 4
        error('MATLAB:rectint:invalidInput', 'A must be an M-by-4 matrix.');
    end
    if numel(db) ~= 2 || db(2) ~= 4
        error('MATLAB:rectint:invalidInput', 'B must be an N-by-4 matrix.');
    end
    m = da(1);
    n = db(1);
    buf = zeros(m * n + 1, 1);
    for i = 1:m
        ax1 = A(i, 1);
        ay1 = A(i, 2);
        ax2 = ax1 + A(i, 3);
        ay2 = ay1 + A(i, 4);
        for j = 1:n
            bx1 = B(j, 1);
            by1 = B(j, 2);
            bx2 = bx1 + B(j, 3);
            by2 = by1 + B(j, 4);
            w = ax2;
            if bx2 < w
                w = bx2;
            end
            wlo = ax1;
            if bx1 > wlo
                wlo = bx1;
            end
            w = w - wlo;
            h = ay2;
            if by2 < h
                h = by2;
            end
            hlo = ay1;
            if by1 > hlo
                hlo = by1;
            end
            h = h - hlo;
            q = i + (j - 1) * m;
            if w > 0 && h > 0
                buf(q) = w * h;
            end
        end
    end

    if m == 1 && n == 1
        a = buf(1);
    elseif m == 1
        a = buf(1, 1:n);
    elseif n == 1
        a = buf(1:m, 1);
    else
        a = zeros(m, n);
        for j = 1:n
            for i = 1:m
                a(i, j) = buf(i + (j - 1) * m);
            end
        end
    end
end
