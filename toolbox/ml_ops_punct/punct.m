function y = punct(x)
%PUNCT Punctuation operator hook.
%   PUNCT is the internal operator method used for punctuation-based
%   operators. As a callable function it accepts no numeric argument in
%   MATLAB, so any call raises an error; TensorLab reproduces that
%   behaviour.
%
%   Algorithm (clean-room): the function performs no numeric computation;
%   it exists only as the punctuation operator hook. No MathWorks sources
%   were consulted.

    y = 0;
    error('MATLAB:punct:NotAFunction', 'The punctuation operator cannot be called as a function.');
end
