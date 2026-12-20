function i = subsindex(obj)
%SUBSINDEX Subscript index conversion hook.
%   SUBSINDEX is the operator method that converts an object to a
%   zero-based subscript index. For numeric (double) input MATLAB raises
%   an error because no conversion is defined; TensorLab reproduces that
%   behaviour.
%
%   Algorithm (clean-room): the function performs no numeric computation;
%   it exists only as the subscript-conversion operator hook. No MathWorks
%   sources were consulted.

    i = 0;
    error('MATLAB:subsindex:UnsupportedClass', 'SUBSINDEX is not defined for values of class ''double''.');
end
