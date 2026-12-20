function mustBeBetween(value, lower, upper)
%MUSTBEBETWEEN Validate that a value lies within an inclusive range.
%   MUSTBEBETWEEN(VALUE,LOWER,UPPER) throws an error unless every element of
%   VALUE satisfies LOWER <= VALUE <= UPPER.  Returns nothing on success.
%
%   Clean-room implementation.  Documented gap: the argument-name form is not
%   supported.

    if any(value < lower)
        error('MATLAB:validators:mustBeBetweenScalarBounds', 'Value must be between the specified bounds.');
    elseif any(value > upper)
        error('MATLAB:validators:mustBeBetweenScalarBounds', 'Value must be between the specified bounds.');
    end
end
