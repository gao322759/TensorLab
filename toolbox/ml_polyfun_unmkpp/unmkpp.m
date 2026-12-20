function [breaks, coefs, pieces, order, dim] = unmkpp(pp)
%UNMKPP Extract piecewise polynomial details.
%   [BREAKS,COEFS,PIECES,ORDER,DIM] = UNMKPP(PP) returns the components of
%   the piecewise polynomial structure PP.
%
%   Clean-room implementation of the documented structure fields.

    if ~strcmp(class(pp), 'struct')
        error('MATLAB:unmkpp:invalidInput', 'PP must be a piecewise polynomial structure.');
    end
    if ~isfield(pp, 'breaks') || ~isfield(pp, 'coefs') || ~isfield(pp, 'pieces') || ~isfield(pp, 'order') || ~isfield(pp, 'dim')
        error('MATLAB:unmkpp:invalidInput', 'PP is missing one or more required fields.');
    end
    breaks = pp.breaks;
    coefs = pp.coefs;
    pieces = pp.pieces;
    order = pp.order;
    dim = pp.dim;
end
