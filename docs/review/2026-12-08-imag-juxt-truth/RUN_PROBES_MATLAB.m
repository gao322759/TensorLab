names = {'i01','i02','i03','i04','i05','i06','i07a','i07b','i07c','i07d', ...
         'i08','i09','i10a','i10b','i11','i12','n01','n02'};
here = fileparts(mfilename('fullpath'));
for k = 1:numel(names)
    clear('x','a','b');
    f = fullfile(here, 'cases', [names{k} '.m']);
    src = fileread(f);
    try
        eval(src);
    catch err
        fprintf('CASE:%s\nERR %s\n', names{k}, err.identifier);
    end
end
