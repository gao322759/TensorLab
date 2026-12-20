function S = spaugment(A, c)
%SPAUGMENT Form the augmented system matrix [c*I A; A' 0].
%   S = SPAUGMENT(A,C) returns the sparse (m+n)-by-(m+n) symmetric
%   indefinite matrix
%
%       S = [ C*I   A  ]
%           [ A'    0  ]
%
%   where A is m-by-n and I is the m-by-m identity.  Such systems arise
%   when a least-squares problem min ||A*x-b|| is solved by the augmented
%   system technique, e.g. in the sparse least-squares solvers.
%
%   Algorithm (clean-room): the augmented (or "bordered") system built from
%   the normal equations of an overdetermined system; see A. Bjorck,
%   "Numerical Methods for Least Squares Problems", SIAM 1996, section 5.2
%   (augmented system formulation).  No MathWorks sources were consulted.
%
%   See also SPCONVERT, LSQR.

arguments
    A
    c
end

[m, n] = size(A);
if numel(c) ~= 1 || ~isreal(c) || c < 0
    error('MATLAB:spaugment:InvalidScale', 'C must be a nonnegative real scalar.');
end
if m == 0 && n == 0
    S = sparse(0, 0);
    return;
end
Af = full(A);
top = [c * eye(m), Af];
bot = [Af', zeros(n, n)];
S = sparse([top; bot]);

end
