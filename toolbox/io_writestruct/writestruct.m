function writestruct(S, filename)
%WRITESTRUCT Write a scalar struct to an XML file (MATLAB-compatible subset).
%   Field order follows the struct's creation order.  Numeric values use
%   the same 5-significant-digit text as MATLAB's num2str; char values are
%   XML-escaped for &, < and >; logical values become true/false; empty
%   numeric fields are omitted.
if nargin < 2
    error('MATLAB:minrhs', 'Not enough input arguments.');
end
if ~isstruct(S)
    error('MATLAB:table:write:UnsupportedInputType', 'Unsupported input type.');
end
fid = fopen(filename, 'w');
if fid < 0
    error('MATLAB:io:xml:writestruct:FileOpen', 'Unable to open file.');
end
fprintf(fid, '%s\n', '<?xml version="1.0" encoding="UTF-8"?>');
names = fieldnames(S);
if numel(names) == 0
    fprintf(fid, '%s\n', '<struct/>');
else
    fprintf(fid, '%s\n', '<struct>');
    ws_body(fid, S, 1);
    fprintf(fid, '%s\n', '</struct>');
end
fclose(fid);
end

function ws_body(fid, S, level)
names = fieldnames(S);
ind = repmat('    ', 1, level);
for k = 1:numel(names)
    nm = char(names(k));
    v = S.(nm);
    if isstruct(v)
        sub = fieldnames(v);
        if numel(sub) == 0
            fprintf(fid, '%s<%s/>\n', ind, nm);
        else
            fprintf(fid, '%s<%s>\n', ind, nm);
            ws_body(fid, v, level + 1);
            fprintf(fid, '%s</%s>\n', ind, nm);
        end
    elseif ischar(v)
        if numel(v) > 0
            e = xml_esc(v);
            fprintf(fid, '%s<%s>%s</%s>\n', ind, nm, e, nm);
        else
            fprintf(fid, '%s<%s></%s>\n', ind, nm, nm);
        end
    elseif islogical(v)
        n = numel(v);
        if n == 1
            if v
                fprintf(fid, '%s<%s>true</%s>\n', ind, nm, nm);
            else
                fprintf(fid, '%s<%s>false</%s>\n', ind, nm, nm);
            end
        else
            for j = 1:n
                if v(j)
                    fprintf(fid, '%s<%s>true</%s>\n', ind, nm, nm);
                else
                    fprintf(fid, '%s<%s>false</%s>\n', ind, nm, nm);
                end
            end
        end
    else
        n = numel(v);
        if n == 1
            fprintf(fid, '%s<%s>%s</%s>\n', ind, nm, xml_num(v), nm);
        else
            for j = 1:n
                fprintf(fid, '%s<%s>%s</%s>\n', ind, nm, xml_num(v(j)), nm);
            end
        end
    end
end
end

function s = xml_esc(v)
s = strrep(v, '&', '&amp;');
s = strrep(s, '<', '&lt;');
s = strrep(s, '>', '&gt;');
end

function s = xml_num(x)
if x == round(x) && abs(x) < 1e15
    s = sprintf('%.0f', x);
    return;
end
if x == 0
    s = '0';
    return;
end
a = abs(x);
e = floor(log10(a));
if e < -4 || e >= 5
    m = x / (10 ^ e);
    t = sprintf('%.4f', m);
    t = regexprep(t, '0+$', '');
    t = regexprep(t, '\.$', '');
    if e < 0
        s = sprintf('%se-%02d', t, abs(e));
    else
        s = sprintf('%se+%02d', t, e);
    end
else
    d = 4 - e;
    t = fmt_fixed(x, d);
    t = regexprep(t, '0+$', '');
    t = regexprep(t, '\.$', '');
    s = t;
end
end

function s = fmt_fixed(x, d)
if d <= 0
    s = sprintf('%.0f', x);
elseif d == 1
    s = sprintf('%.1f', x);
elseif d == 2
    s = sprintf('%.2f', x);
elseif d == 3
    s = sprintf('%.3f', x);
elseif d == 4
    s = sprintf('%.4f', x);
elseif d == 5
    s = sprintf('%.5f', x);
elseif d == 6
    s = sprintf('%.6f', x);
elseif d == 7
    s = sprintf('%.7f', x);
else
    s = sprintf('%.8f', x);
end
end
