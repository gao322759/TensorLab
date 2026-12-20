function tf = isprop(obj, name)
%ISPROP True if property exists.
%   TF = ISPROP(OBJ,NAME) returns true when NAME is a property of the object
%   OBJ and false otherwise.  Struct fields are not properties, so structs
%   always return false (MATLAB R2026a behaviour).
%
%   Clean-room implementation: property access is probed dynamically.
%   NOTE (gap): MATLAB R2026a on this machine terminates with an access
%   violation for non-object inputs such as ISPROP(1,'a'), so those inputs
%   return false here and are not covered by the white-box comparison.

    tf = false;
    if ~strcmp(class(name), 'char')
        error('MATLAB:isprop:invalidPropertyName', 'Property name must be a character vector.');
    end
    ca = class(obj);
    if strcmp(ca, 'struct') || strcmp(ca, 'cell') || strcmp(ca, 'char') || isnumeric(obj) || islogical(obj)
        return;
    end
    try
        v = obj.(name);
        tf = true;
    catch
        tf = false;
    end
end
