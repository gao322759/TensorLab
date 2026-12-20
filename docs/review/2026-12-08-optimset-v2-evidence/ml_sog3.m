fid = fopen('C:\Users\admin\AppData\Local\Temp\tlml\ml_sog3.result.txt', 'w', 'n', 'UTF-8');
try
    o = optimset('SpecifyObjectiveGradient', true);
    fprintf(fid, 'SOG_ACCEPTED numel=%d\n', numel(fieldnames(o)));
catch e
    fprintf(fid, 'SOG_ID=%s\n', e.identifier);
    fprintf(fid, 'SOG_MSG=%s\n', e.message);
end
try
    o3 = optimset('GradObj','on','SpecifyObjectiveGradient',false);
    fprintf(fid, 'CONFLICT_ACCEPTED numel=%d\n', numel(fieldnames(o3)));
catch e
    fprintf(fid, 'CONFLICT_ID=%s\n', e.identifier);
    fprintf(fid, 'CONFLICT_MSG=%s\n', e.message);
end
o2 = optimset('GradObj','on');
fprintf(fid, 'GRADOBJ numel=%d hasGradObj=%d hasSOG=%d val=%s\n', numel(fieldnames(o2)), isfield(o2,'GradObj'), isfield(o2,'SpecifyObjectiveGradient'), o2.GradObj);
fclose(fid);