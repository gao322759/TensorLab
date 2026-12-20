function tf = isdicom(filename)
%ISDICOM True for a DICOM file (preamble followed by the 'DICM' marker).
fid = fopen(filename, 'r');
if fid < 0
    error('isdicom:fileOpen', 'isdicom: cannot open file');
end
head = fread(fid, 132, 'uint8');
fclose(fid);
tf = false;
if numel(head) == 132
    bytes = head(129:132);
    code = char(reshape(bytes, 1, numel(bytes)));
    tf = isequal(code, 'DICM');
end
end
