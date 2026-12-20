% CRLF mechanism probe (ASCII only).
% Purpose: distinguish (a) MATLAB itself emits CRLF from (b) the Windows stream layer
% translates a bare LF into CRLF for non-console handles.
% Case A prints a bare LF; case B prints an explicit CR LF.
% If the capture shows A -> 0D 0A and B -> 0D 0D 0A, translation happened (case b).
% If the capture shows A -> 0A and B -> 0D 0A, the bytes are raw (no translation).
fprintf(1, 'A_LF\n');
fprintf(1, 'B_CRLF\r\n');
fprintf(1, 'C_END\n');
% Same two payloads into files opened in text ('w') and binary ('wb') mode.
fw = fopen('fopen_w.txt', 'w');
fprintf(fw, 'X\n');
fclose(fw);
fb = fopen('fopen_wb.txt', 'wb');
fprintf(fb, 'Y\n');
fclose(fb);
disp('DONE');
