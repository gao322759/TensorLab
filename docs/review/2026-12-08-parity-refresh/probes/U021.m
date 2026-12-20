% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('asManyOfPattern'); h();
    fprintf('@@824:asManyOfPattern\tNOERROR\t\n');
catch err
    fprintf('@@824:asManyOfPattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('caseInsensitivePattern'); h();
    fprintf('@@825:caseInsensitivePattern\tNOERROR\t\n');
catch err
    fprintf('@@825:caseInsensitivePattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('caseSensitivePattern'); h();
    fprintf('@@826:caseSensitivePattern\tNOERROR\t\n');
catch err
    fprintf('@@826:caseSensitivePattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('characterListPattern'); h();
    fprintf('@@827:characterListPattern\tNOERROR\t\n');
catch err
    fprintf('@@827:characterListPattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('digitBoundary'); h();
    fprintf('@@828:digitBoundary\tNOERROR\t\n');
catch err
    fprintf('@@828:digitBoundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('letterBoundary'); h();
    fprintf('@@829:letterBoundary\tNOERROR\t\n');
catch err
    fprintf('@@829:letterBoundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lineBoundary'); h();
    fprintf('@@830:lineBoundary\tNOERROR\t\n');
catch err
    fprintf('@@830:lineBoundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lookAheadBoundary'); h();
    fprintf('@@831:lookAheadBoundary\tNOERROR\t\n');
catch err
    fprintf('@@831:lookAheadBoundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lookBehindBoundary'); h();
    fprintf('@@832:lookBehindBoundary\tNOERROR\t\n');
catch err
    fprintf('@@832:lookBehindBoundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('maskedPattern'); h();
    fprintf('@@833:maskedPattern\tNOERROR\t\n');
catch err
    fprintf('@@833:maskedPattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('namedPattern'); h();
    fprintf('@@834:namedPattern\tNOERROR\t\n');
catch err
    fprintf('@@834:namedPattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('optionalPattern'); h();
    fprintf('@@835:optionalPattern\tNOERROR\t\n');
catch err
    fprintf('@@835:optionalPattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('possessivePattern'); h();
    fprintf('@@836:possessivePattern\tNOERROR\t\n');
catch err
    fprintf('@@836:possessivePattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('whitespaceBoundary'); h();
    fprintf('@@837:whitespaceBoundary\tNOERROR\t\n');
catch err
    fprintf('@@837:whitespaceBoundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('whitespacePattern'); h();
    fprintf('@@838:whitespacePattern\tNOERROR\t\n');
catch err
    fprintf('@@838:whitespacePattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('sysobjupdate'); h();
    fprintf('@@839:sysobjupdate\tNOERROR\t\n');
catch err
    fprintf('@@839:sysobjupdate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('backgroundPool'); h();
    fprintf('@@840:backgroundPool\tNOERROR\t\n');
catch err
    fprintf('@@840:backgroundPool\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('runperf'); h();
    fprintf('@@841:runperf\tNOERROR\t\n');
catch err
    fprintf('@@841:runperf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('testrunner'); h();
    fprintf('@@842:testrunner\tNOERROR\t\n');
catch err
    fprintf('@@842:testrunner\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('simulinkts2ts'); h();
    fprintf('@@843:simulinkts2ts\tNOERROR\t\n');
catch err
    fprintf('@@843:simulinkts2ts\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('timeseries'); h();
    fprintf('@@844:timeseries\tNOERROR\t\n');
catch err
    fprintf('@@844:timeseries\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsAlignSizes'); h();
    fprintf('@@845:tsAlignSizes\tNOERROR\t\n');
catch err
    fprintf('@@845:tsAlignSizes\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsAnalyzeAbsTime'); h();
    fprintf('@@846:tsAnalyzeAbsTime\tNOERROR\t\n');
catch err
    fprintf('@@846:tsAnalyzeAbsTime\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsarrayFcn'); h();
    fprintf('@@847:tsarrayFcn\tNOERROR\t\n');
catch err
    fprintf('@@847:tsarrayFcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsChkTime'); h();
    fprintf('@@848:tsChkTime\tNOERROR\t\n');
catch err
    fprintf('@@848:tsChkTime\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tscollection'); h();
    fprintf('@@849:tscollection\tNOERROR\t\n');
catch err
    fprintf('@@849:tscollection\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsdateinterval'); h();
    fprintf('@@850:tsdateinterval\tNOERROR\t\n');
catch err
    fprintf('@@850:tsdateinterval\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsgetDateFormat'); h();
    fprintf('@@851:tsgetDateFormat\tNOERROR\t\n');
catch err
    fprintf('@@851:tsgetDateFormat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsgetrelativetime'); h();
    fprintf('@@852:tsgetrelativetime\tNOERROR\t\n');
catch err
    fprintf('@@852:tsgetrelativetime\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsinterp'); h();
    fprintf('@@853:tsinterp\tNOERROR\t\n');
catch err
    fprintf('@@853:tsinterp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsIsDateFormat'); h();
    fprintf('@@854:tsIsDateFormat\tNOERROR\t\n');
catch err
    fprintf('@@854:tsIsDateFormat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsIsSameTime'); h();
    fprintf('@@855:tsIsSameTime\tNOERROR\t\n');
catch err
    fprintf('@@855:tsIsSameTime\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnaniqr'); h();
    fprintf('@@856:tsnaniqr\tNOERROR\t\n');
catch err
    fprintf('@@856:tsnaniqr\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnanmax'); h();
    fprintf('@@857:tsnanmax\tNOERROR\t\n');
catch err
    fprintf('@@857:tsnanmax\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnanmean'); h();
    fprintf('@@858:tsnanmean\tNOERROR\t\n');
catch err
    fprintf('@@858:tsnanmean\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnanmedian'); h();
    fprintf('@@859:tsnanmedian\tNOERROR\t\n');
catch err
    fprintf('@@859:tsnanmedian\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnanmin'); h();
    fprintf('@@860:tsnanmin\tNOERROR\t\n');
catch err
    fprintf('@@860:tsnanmin\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnanmode'); h();
    fprintf('@@861:tsnanmode\tNOERROR\t\n');
catch err
    fprintf('@@861:tsnanmode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnanstd'); h();
    fprintf('@@862:tsnanstd\tNOERROR\t\n');
catch err
    fprintf('@@862:tsnanstd\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnansum'); h();
    fprintf('@@863:tsnansum\tNOERROR\t\n');
catch err
    fprintf('@@863:tsnansum\tCAUGHT\t%s\n', err.message);
end
