% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('echodemo'); h();
    fprintf('@@663:echodemo\tNOERROR\t\n');
catch err
    fprintf('@@663:echodemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('helpbrowser'); h();
    fprintf('@@664:helpbrowser\tNOERROR\t\n');
catch err
    fprintf('@@664:helpbrowser\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('helpdesk'); h();
    fprintf('@@665:helpdesk\tNOERROR\t\n');
catch err
    fprintf('@@665:helpdesk\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('helpwin'); h();
    fprintf('@@666:helpwin\tNOERROR\t\n');
catch err
    fprintf('@@666:helpwin\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('info'); h();
    fprintf('@@667:info\tNOERROR\t\n');
catch err
    fprintf('@@667:info\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lookfor'); h();
    fprintf('@@668:lookfor\tNOERROR\t\n');
catch err
    fprintf('@@668:lookfor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('openExample'); h();
    fprintf('@@669:openExample\tNOERROR\t\n');
catch err
    fprintf('@@669:openExample\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('patchdemoxmlfile'); h();
    fprintf('@@670:patchdemoxmlfile\tNOERROR\t\n');
catch err
    fprintf('@@670:patchdemoxmlfile\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('support'); h();
    fprintf('@@671:support\tNOERROR\t\n');
catch err
    fprintf('@@671:support\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('whatsnew'); h();
    fprintf('@@673:whatsnew\tNOERROR\t\n');
catch err
    fprintf('@@673:whatsnew\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('evalMatlabColon'); h();
    fprintf('@@674:evalMatlabColon\tNOERROR\t\n');
catch err
    fprintf('@@674:evalMatlabColon\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('htmlviewer'); h();
    fprintf('@@675:htmlviewer\tNOERROR\t\n');
catch err
    fprintf('@@675:htmlviewer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cmunique'); h();
    fprintf('@@676:cmunique\tNOERROR\t\n');
catch err
    fprintf('@@676:cmunique\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rgb2ind'); h();
    fprintf('@@677:rgb2ind\tNOERROR\t\n');
catch err
    fprintf('@@677:rgb2ind\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('initializeMetadataStruct'); h();
    fprintf('@@678:initializeMetadataStruct\tNOERROR\t\n');
catch err
    fprintf('@@678:initializeMetadataStruct\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('indentcode'); h();
    fprintf('@@679:indentcode\tNOERROR\t\n');
catch err
    fprintf('@@679:indentcode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('listLength'); h();
    fprintf('@@680:listLength\tNOERROR\t\n');
catch err
    fprintf('@@680:listLength\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('createSymbolicLink'); h();
    fprintf('@@681:createSymbolicLink\tNOERROR\t\n');
catch err
    fprintf('@@681:createSymbolicLink\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('datastore'); h();
    fprintf('@@682:datastore\tNOERROR\t\n');
catch err
    fprintf('@@682:datastore\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('delimitedTextImportOptions'); h();
    fprintf('@@683:delimitedTextImportOptions\tNOERROR\t\n');
catch err
    fprintf('@@683:delimitedTextImportOptions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('filePermissions'); h();
    fprintf('@@684:filePermissions\tNOERROR\t\n');
catch err
    fprintf('@@684:filePermissions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fixedWidthImportOptions'); h();
    fprintf('@@685:fixedWidthImportOptions\tNOERROR\t\n');
catch err
    fprintf('@@685:fixedWidthImportOptions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ftp'); h();
    fprintf('@@686:ftp\tNOERROR\t\n');
catch err
    fprintf('@@686:ftp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('htmlImportOptions'); h();
    fprintf('@@687:htmlImportOptions\tNOERROR\t\n');
catch err
    fprintf('@@687:htmlImportOptions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imageDatastore'); h();
    fprintf('@@688:imageDatastore\tNOERROR\t\n');
catch err
    fprintf('@@688:imageDatastore\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('jsonImportOptions'); h();
    fprintf('@@689:jsonImportOptions\tNOERROR\t\n');
catch err
    fprintf('@@689:jsonImportOptions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('memmap_data_handle_holder'); h();
    fprintf('@@690:memmap_data_handle_holder\tNOERROR\t\n');
catch err
    fprintf('@@690:memmap_data_handle_holder\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('parquetwrite'); h();
    fprintf('@@691:parquetwrite\tNOERROR\t\n');
catch err
    fprintf('@@691:parquetwrite\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('readdictionary'); h();
    fprintf('@@692:readdictionary\tNOERROR\t\n');
catch err
    fprintf('@@692:readdictionary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('recycle'); h();
    fprintf('@@693:recycle\tNOERROR\t\n');
catch err
    fprintf('@@693:recycle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('sftp'); h();
    fprintf('@@694:sftp\tNOERROR\t\n');
catch err
    fprintf('@@694:sftp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('spreadsheetDatastore'); h();
    fprintf('@@695:spreadsheetDatastore\tNOERROR\t\n');
catch err
    fprintf('@@695:spreadsheetDatastore\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tabularTextDatastore'); h();
    fprintf('@@696:tabularTextDatastore\tNOERROR\t\n');
catch err
    fprintf('@@696:tabularTextDatastore\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('wordDocumentImportOptions'); h();
    fprintf('@@697:wordDocumentImportOptions\tNOERROR\t\n');
catch err
    fprintf('@@697:wordDocumentImportOptions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('writedictionary'); h();
    fprintf('@@698:writedictionary\tNOERROR\t\n');
catch err
    fprintf('@@698:writedictionary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('xlsfinfo'); h();
    fprintf('@@699:xlsfinfo\tNOERROR\t\n');
catch err
    fprintf('@@699:xlsfinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('xmlImportOptions'); h();
    fprintf('@@700:xmlImportOptions\tNOERROR\t\n');
catch err
    fprintf('@@700:xmlImportOptions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('callSoapService'); h();
    fprintf('@@701:callSoapService\tNOERROR\t\n');
catch err
    fprintf('@@701:callSoapService\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('createClassFromWsdl'); h();
    fprintf('@@702:createClassFromWsdl\tNOERROR\t\n');
catch err
    fprintf('@@702:createClassFromWsdl\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('createSoapMessage'); h();
    fprintf('@@703:createSoapMessage\tNOERROR\t\n');
catch err
    fprintf('@@703:createSoapMessage\tCAUGHT\t%s\n', err.message);
end
