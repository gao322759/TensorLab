function t = matfinfo(filename)
%MATFINFO Summary of a MAT-file header.
%   T = MATFINFO(FILENAME) returns the character vector 'MAT-file' when
%   FILENAME starts with a MATLAB MAT-file header (MAT v5 and later,
%   including the v7.3 HDF5 userblock), and an empty character vector
%   otherwise. Non-character inputs and unreadable files also yield an
%   empty character vector, matching MATLAB R2026a.

if nargin < 1
    return;
end
if nargin > 1
    error('MATLAB:narginchk:tooManyInputs', 'Too many input arguments.');
end

t = char([]);
if ~ischar(filename)
    return;
end

try
    fid = fopen(filename, 'r');
catch
    return;
end
if fid < 0
    return;
end
bytes = fread(fid, 128, 'uint8');
fclose(fid);

bytes = reshape(bytes, 1, numel(bytes));
if numel(bytes) < 128
    return;
end

signature = char([77 65 84 76 65 66 32 53 46 48 32 77 65 84 45 102 105 108 101]);
if ~isequal(char(bytes(1:19)), signature)
    return;
end

little_endian = (bytes(127) == 73) && (bytes(128) == 77);
big_endian = (bytes(127) == 77) && (bytes(128) == 73);
if little_endian
    version = double(bytes(125)) + 256 * double(bytes(126));
elseif big_endian
    version = 256 * double(bytes(125)) + double(bytes(126));
else
    return;
end

if version == 256 || version == 512
    t = 'MAT-file';
end
end
