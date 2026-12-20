% xchk_locale.m -- record the locale provenance needed to make message byte-length/sha claims auditable.
% ASCII-only output: any non-ASCII field value is replaced by a marker so the file itself stays pure ASCII.
cnt = 0;
fprintf('LOCALE|LANG=[%s]\n', getenv('LANG')); cnt = cnt + 1;
fprintf('LOCALE|LC_ALL=[%s]\n', getenv('LC_ALL')); cnt = cnt + 1;
fprintf('LOCALE|DefaultCharacterSet=[%s]\n', feature('DefaultCharacterSet')); cnt = cnt + 1;
fprintf('LOCALE|computer=[%s]\n', computer); cnt = cnt + 1;
fprintf('LOCALE|matlab_version=[%s]\n', version); cnt = cnt + 1;
fprintf('LOCALE|sampled_at=%s\n', datestr(now, 'yyyy-mm-ddTHH:MM:SS')); cnt = cnt + 1;

try
    c = System.Globalization.CultureInfo.CurrentCulture;
    fprintf('LOCALE|culture_name=[%s]\n', char(c.Name)); cnt = cnt + 1;
    fprintf('LOCALE|culture_ietf=[%s]\n', char(c.IetfLanguageTag)); cnt = cnt + 1;
catch
    fprintf('LOCALE|culture=UNAVAILABLE\n'); cnt = cnt + 1;
end

try
    loc = feature('locale');
    fn = fieldnames(loc);
    fprintf('LOCALE|feature_locale_fields=[%s]\n', strjoin(fn(:)', ',')); cnt = cnt + 1;
    for k = 1:numel(fn)
        v = loc.(fn{k});
        if ischar(v)
            if all(double(v) < 128)
                fprintf('LOCALE|fl_%s=[%s]\n', lower(fn{k}), v); cnt = cnt + 1;
            else
                fprintf('LOCALE|fl_%s=[NON_ASCII_OMITTED]\n', lower(fn{k})); cnt = cnt + 1;
            end
        end
    end
catch
    fprintf('LOCALE|feature_locale=UNAVAILABLE\n'); cnt = cnt + 1;
end

fprintf('LOCALE_COUNT|EXPECT_GE=6|ACTUAL=%d\n', cnt);
