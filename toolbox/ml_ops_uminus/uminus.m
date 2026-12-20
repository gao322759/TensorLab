function B = uminus(A)
%UMINUS Unary minus.
%   B = UMINUS(A) is the unary minus operator, i.e. B = -A, provided as a
%   callable function for symmetry with UPLUS.
%
%   Algorithm (clean-room): elementwise negation via subtraction from zero
%   (avoids re-dispatching to the operator itself). No MathWorks sources
%   were consulted.
%
%   See also UPLUS.

    B = 0 - A;
end
