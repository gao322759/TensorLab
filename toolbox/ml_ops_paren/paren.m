function y = paren(x)
%PAREN Parenthesis operator hook.
%   PAREN is the internal operator method used for indexed
%   subreferencing. As a callable function it accepts no numeric argument
%   in MATLAB, so any call raises an error; TensorLab reproduces that
%   behaviour.
%
%   Algorithm (clean-room): the function performs no numeric computation;
%   it exists only as the parenthesis operator hook. No MathWorks sources
%   were consulted.

    y = 0;
    error('MATLAB:paren:NotAFunction', 'The parenthesis operator cannot be called as a function.');
end
