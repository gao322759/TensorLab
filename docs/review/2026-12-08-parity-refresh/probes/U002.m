% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('ezplot3'); h();
    fprintf('@@42:ezplot3\tNOERROR\t\n');
catch err
    fprintf('@@42:ezplot3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezpolar'); h();
    fprintf('@@43:ezpolar\tNOERROR\t\n');
catch err
    fprintf('@@43:ezpolar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezsurf'); h();
    fprintf('@@44:ezsurf\tNOERROR\t\n');
catch err
    fprintf('@@44:ezsurf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezsurfc'); h();
    fprintf('@@45:ezsurfc\tNOERROR\t\n');
catch err
    fprintf('@@45:ezsurfc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fimplicit'); h();
    fprintf('@@46:fimplicit\tNOERROR\t\n');
catch err
    fprintf('@@46:fimplicit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fimplicit3'); h();
    fprintf('@@47:fimplicit3\tNOERROR\t\n');
catch err
    fprintf('@@47:fimplicit3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fmesh'); h();
    fprintf('@@48:fmesh\tNOERROR\t\n');
catch err
    fprintf('@@48:fmesh\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fplot'); h();
    fprintf('@@49:fplot\tNOERROR\t\n');
catch err
    fprintf('@@49:fplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fplot3'); h();
    fprintf('@@50:fplot3\tNOERROR\t\n');
catch err
    fprintf('@@50:fplot3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fpolarplot'); h();
    fprintf('@@51:fpolarplot\tNOERROR\t\n');
catch err
    fprintf('@@51:fpolarplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('analyzeCodeCompatibility'); h();
    fprintf('@@52:analyzeCodeCompatibility\tNOERROR\t\n');
catch err
    fprintf('@@52:analyzeCodeCompatibility\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('codeAnalyzer'); h();
    fprintf('@@53:codeAnalyzer\tNOERROR\t\n');
catch err
    fprintf('@@53:codeAnalyzer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('CodeCompatibilityAnalysis'); h();
    fprintf('@@54:CodeCompatibilityAnalysis\tNOERROR\t\n');
catch err
    fprintf('@@54:CodeCompatibilityAnalysis\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('codeCompatibilityAnalyzer'); h();
    fprintf('@@55:codeCompatibilityAnalyzer\tNOERROR\t\n');
catch err
    fprintf('@@55:codeCompatibilityAnalyzer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('codeCompatibilityReport'); h();
    fprintf('@@56:codeCompatibilityReport\tNOERROR\t\n');
catch err
    fprintf('@@56:codeCompatibilityReport\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('codeIssues'); h();
    fprintf('@@57:codeIssues\tNOERROR\t\n');
catch err
    fprintf('@@57:codeIssues\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('arrayviewfunc'); h();
    fprintf('@@58:arrayviewfunc\tNOERROR\t\n');
catch err
    fprintf('@@58:arrayviewfunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('checkcode'); h();
    fprintf('@@59:checkcode\tNOERROR\t\n');
catch err
    fprintf('@@59:checkcode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('code2html'); h();
    fprintf('@@60:code2html\tNOERROR\t\n');
catch err
    fprintf('@@60:code2html\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('codetoolsswitchyard'); h();
    fprintf('@@61:codetoolsswitchyard\tNOERROR\t\n');
catch err
    fprintf('@@61:codetoolsswitchyard\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('commandhistory'); h();
    fprintf('@@62:commandhistory\tNOERROR\t\n');
catch err
    fprintf('@@62:commandhistory\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('commandwindow'); h();
    fprintf('@@63:commandwindow\tNOERROR\t\n');
catch err
    fprintf('@@63:commandwindow\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('commonplotfunc'); h();
    fprintf('@@64:commonplotfunc\tNOERROR\t\n');
catch err
    fprintf('@@64:commonplotfunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('convertSpreadsheetDates'); h();
    fprintf('@@65:convertSpreadsheetDates\tNOERROR\t\n');
catch err
    fprintf('@@65:convertSpreadsheetDates\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('convertSpreadsheetExcelDates'); h();
    fprintf('@@66:convertSpreadsheetExcelDates\tNOERROR\t\n');
catch err
    fprintf('@@66:convertSpreadsheetExcelDates\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('DataTipUtilities'); h();
    fprintf('@@67:DataTipUtilities\tNOERROR\t\n');
catch err
    fprintf('@@67:DataTipUtilities\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dbdown'); h();
    fprintf('@@69:dbdown\tNOERROR\t\n');
catch err
    fprintf('@@69:dbdown\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dbmex'); h();
    fprintf('@@70:dbmex\tNOERROR\t\n');
catch err
    fprintf('@@70:dbmex\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dbup'); h();
    fprintf('@@74:dbup\tNOERROR\t\n');
catch err
    fprintf('@@74:dbup\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('debug'); h();
    fprintf('@@75:debug\tNOERROR\t\n');
catch err
    fprintf('@@75:debug\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('export'); h();
    fprintf('@@77:export\tNOERROR\t\n');
catch err
    fprintf('@@77:export\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('FilePathState'); h();
    fprintf('@@78:FilePathState\tNOERROR\t\n');
catch err
    fprintf('@@78:FilePathState\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fixquote'); h();
    fprintf('@@79:fixquote\tNOERROR\t\n');
catch err
    fprintf('@@79:fixquote\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('functionhintsfunc'); h();
    fprintf('@@80:functionhintsfunc\tNOERROR\t\n');
catch err
    fprintf('@@80:functionhintsfunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('generateProfilerSelect'); h();
    fprintf('@@81:generateProfilerSelect\tNOERROR\t\n');
catch err
    fprintf('@@81:generateProfilerSelect\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('grabcode'); h();
    fprintf('@@82:grabcode\tNOERROR\t\n');
catch err
    fprintf('@@82:grabcode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imageview'); h();
    fprintf('@@83:imageview\tNOERROR\t\n');
catch err
    fprintf('@@83:imageview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('initdesktoputils'); h();
    fprintf('@@84:initdesktoputils\tNOERROR\t\n');
catch err
    fprintf('@@84:initdesktoputils\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('m2struct'); h();
    fprintf('@@85:m2struct\tNOERROR\t\n');
catch err
    fprintf('@@85:m2struct\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('makemcode'); h();
    fprintf('@@86:makemcode\tNOERROR\t\n');
catch err
    fprintf('@@86:makemcode\tCAUGHT\t%s\n', err.message);
end
