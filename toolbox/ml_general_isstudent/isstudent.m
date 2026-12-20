function tf = isstudent()
%ISSTUDENT True for a student-version license.
%   TF = ISSTUDENT() returns logical true when running a student-version
%   license.
%
%   Clean-room implementation.  Documented gap: TensorLab has no license
%   concept, so this always returns false.

    tf = false;
end
