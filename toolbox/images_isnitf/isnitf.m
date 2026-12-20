function tf = isnitf(filename)
%ISNITF Determine whether a file is a NITF file.
%   TF = ISNITF(FILENAME) is true when the file starts with the NITF magic
%   and version header ('NITF' + two digits + '.' + two digits) and is large
%   enough to hold a NITF file header. Missing files raise an error.

tf = false;
if nargin < 1
    error('images:isnitf:notEnoughInputs', 'Not enough input arguments.');
end
if ~ischar(filename)
    error('images:isnitf:invalidInput', 'FILENAME must be a character vector.');
end

fid = fopen(filename, 'r');
if fid < 0
    error('images:isnitf:fileOpen', 'Unable to open the file.');
end
fseek(fid, 0, 'eof');
length = ftell(fid);
fseek(fid, 0, 'bof');
if length < 354
    fclose(fid);
    return;
end
bytes = fread(fid, 9, 'uint8');
fclose(fid);

bytes = reshape(bytes, 1, numel(bytes));
if numel(bytes) < 9
    return;
end
signature = char([78 73 84 70]);
if ~isequal(char(bytes(1:4)), signature)
    return;
end
digits_ok = bytes(5) >= 48 && bytes(5) <= 57 && bytes(6) >= 48 && bytes(6) <= 57;
digits_ok = digits_ok && bytes(8) >= 48 && bytes(8) <= 57 && bytes(9) >= 48 && bytes(9) <= 57;
tf = digits_ok && bytes(7) == 46;
end
