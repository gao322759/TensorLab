function D = dither(I)
%DITHER Convert a grayscale image to a binary image with dithering.
%   D = DITHER(I) converts the intensity image I to a binary image using
%   Floyd-Steinberg error diffusion.  I is scaled to [0,1] when needed.
%
%   Clean-room implementation.  Returns a numeric 0/1 array (MATLAB returns
%   a logical array).

    x = double(I);
    m1 = max(x);
    mx = max(m1);
    if mx > 1
        x = x / 255;
    end
    dims = size(x);
    nr = dims(1);
    nc = dims(2);
    y = x;
    D = zeros(nr, nc);
    for i = 1:nr
        for j = 1:nc
            v = y(i, j);
            if v >= 0.5
                o = 1;
            else
                o = 0;
            end
            D(i, j) = o;
            e = v - o;
            if j < nc
                y(i, j + 1) = y(i, j + 1) + e * 7 / 16;
            end
            if i < nr
                if j > 1
                    y(i + 1, j - 1) = y(i + 1, j - 1) + e * 3 / 16;
                end
                y(i + 1, j) = y(i + 1, j) + e * 5 / 16;
                if j < nc
                    y(i + 1, j + 1) = y(i + 1, j + 1) + e * 1 / 16;
                end
            end
        end
    end
end
