function pp = mkpp(breaks, coefs)
%MKPP Make piecewise polynomial.
%   PP = MKPP(BREAKS,COEFS) builds the piecewise polynomial structure used
%   by PPVAL.  COEFS is an L-by-ORDER matrix, highest power first.
%
%   Clean-room implementation of the documented structure fields:
%   form/breaks/coefs/pieces/order/dim.

    d = size(coefs);
    if numel(d) ~= 2
        error('MATLAB:mkpp:invalidCoefs', 'COEFS must be a matrix.');
    end
    nb = numel(breaks);
    if nb ~= d(1) + 1
        error('MATLAB:mkpp:breaksCoefsMismatch', 'BREAKS must have one more element than the number of pieces.');
    end
    pieces = d(1);
    order = d(2);
    pp = struct('form', 'pp', 'breaks', breaks, 'coefs', coefs, 'pieces', pieces, 'order', order, 'dim', 1);
end
