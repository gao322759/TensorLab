function tf = isdpx(filename)
%ISDPX True for a DPX image file (SDPX or XPDS magic in the first four bytes).
fid = fopen(filename, 'r');
if fid < 0
    error('isdpx:fileOpen', 'isdpx: cannot open file');
end
head = fread(fid, 4, 'uint8');
fclose(fid);
tf = false;
if numel(head) == 4
    code = char(head');
    tf = isequal(code, 'SDPX') || isequal(code, 'XPDS');
end
end
