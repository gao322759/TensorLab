function a = polyarea(x, y)
%POLYAREA Area of polygon.
%   A = POLYAREA(X,Y) returns the area of the polygon with vertices (X,Y).
%
%   Clean-room implementation: shoelace (surveyor's) formula.

    n = numel(x);
    if n < 3
        error('MATLAB:polyarea:NotEnoughVertices', 'Polygon must have at least three vertices.');
    end
    s = 0;
    for i = 1:n
        j = i + 1;
        if j > n
            j = 1;
        end
        s = s + x(i) * y(j) - x(j) * y(i);
    end
    a = abs(s) / 2;
end
