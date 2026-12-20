% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('awtinvoke'); h();
    fprintf('@@904:awtinvoke\tNOERROR\t\n');
catch err
    fprintf('@@904:awtinvoke\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('btndown'); h();
    fprintf('@@905:btndown\tNOERROR\t\n');
catch err
    fprintf('@@905:btndown\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('btngroup'); h();
    fprintf('@@906:btngroup\tNOERROR\t\n');
catch err
    fprintf('@@906:btngroup\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('btnicon'); h();
    fprintf('@@907:btnicon\tNOERROR\t\n');
catch err
    fprintf('@@907:btnicon\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('btnpress'); h();
    fprintf('@@908:btnpress\tNOERROR\t\n');
catch err
    fprintf('@@908:btnpress\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('btnresize'); h();
    fprintf('@@909:btnresize\tNOERROR\t\n');
catch err
    fprintf('@@909:btnresize\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('btnstate'); h();
    fprintf('@@910:btnstate\tNOERROR\t\n');
catch err
    fprintf('@@910:btnstate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('btnup'); h();
    fprintf('@@911:btnup\tNOERROR\t\n');
catch err
    fprintf('@@911:btnup\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cshelp'); h();
    fprintf('@@913:cshelp\tNOERROR\t\n');
catch err
    fprintf('@@913:cshelp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dialog'); h();
    fprintf('@@914:dialog\tNOERROR\t\n');
catch err
    fprintf('@@914:dialog\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('disableLegacyPadding'); h();
    fprintf('@@915:disableLegacyPadding\tNOERROR\t\n');
catch err
    fprintf('@@915:disableLegacyPadding\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('editmenufcn'); h();
    fprintf('@@917:editmenufcn\tNOERROR\t\n');
catch err
    fprintf('@@917:editmenufcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('enableLegacyPadding'); h();
    fprintf('@@918:enableLegacyPadding\tNOERROR\t\n');
catch err
    fprintf('@@918:enableLegacyPadding\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('errordlg'); h();
    fprintf('@@919:errordlg\tNOERROR\t\n');
catch err
    fprintf('@@919:errordlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('export2wsdlg'); h();
    fprintf('@@920:export2wsdlg\tNOERROR\t\n');
catch err
    fprintf('@@920:export2wsdlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('figflag'); h();
    fprintf('@@921:figflag\tNOERROR\t\n');
catch err
    fprintf('@@921:figflag\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fignamer'); h();
    fprintf('@@922:fignamer\tNOERROR\t\n');
catch err
    fprintf('@@922:fignamer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('filemenufcn'); h();
    fprintf('@@923:filemenufcn\tNOERROR\t\n');
catch err
    fprintf('@@923:filemenufcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('findfigs'); h();
    fprintf('@@924:findfigs\tNOERROR\t\n');
catch err
    fprintf('@@924:findfigs\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getDefaultFigurePosition'); h();
    fprintf('@@925:getDefaultFigurePosition\tNOERROR\t\n');
catch err
    fprintf('@@925:getDefaultFigurePosition\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getDefaultFigureUnits'); h();
    fprintf('@@926:getDefaultFigureUnits\tNOERROR\t\n');
catch err
    fprintf('@@926:getDefaultFigureUnits\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getpixelposition'); h();
    fprintf('@@927:getpixelposition\tNOERROR\t\n');
catch err
    fprintf('@@927:getpixelposition\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getptr'); h();
    fprintf('@@928:getptr\tNOERROR\t\n');
catch err
    fprintf('@@928:getptr\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getstatus'); h();
    fprintf('@@929:getstatus\tNOERROR\t\n');
catch err
    fprintf('@@929:getstatus\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getuimode'); h();
    fprintf('@@930:getuimode\tNOERROR\t\n');
catch err
    fprintf('@@930:getuimode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('guidata'); h();
    fprintf('@@932:guidata\tNOERROR\t\n');
catch err
    fprintf('@@932:guidata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('guihandles'); h();
    fprintf('@@933:guihandles\tNOERROR\t\n');
catch err
    fprintf('@@933:guihandles\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hasuimode'); h();
    fprintf('@@934:hasuimode\tNOERROR\t\n');
catch err
    fprintf('@@934:hasuimode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('helpdlg'); h();
    fprintf('@@935:helpdlg\tNOERROR\t\n');
catch err
    fprintf('@@935:helpdlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('helpmenufcn'); h();
    fprintf('@@936:helpmenufcn\tNOERROR\t\n');
catch err
    fprintf('@@936:helpmenufcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('icondisp'); h();
    fprintf('@@937:icondisp\tNOERROR\t\n');
catch err
    fprintf('@@937:icondisp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('insertmenufcn'); h();
    fprintf('@@939:insertmenufcn\tNOERROR\t\n');
catch err
    fprintf('@@939:insertmenufcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isactiveuimode'); h();
    fprintf('@@941:isactiveuimode\tNOERROR\t\n');
catch err
    fprintf('@@941:isactiveuimode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javacomponent'); h();
    fprintf('@@942:javacomponent\tNOERROR\t\n');
catch err
    fprintf('@@942:javacomponent\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('listfonts'); h();
    fprintf('@@944:listfonts\tNOERROR\t\n');
catch err
    fprintf('@@944:listfonts\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('makemenu'); h();
    fprintf('@@945:makemenu\tNOERROR\t\n');
catch err
    fprintf('@@945:makemenu\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('menulabel'); h();
    fprintf('@@947:menulabel\tNOERROR\t\n');
catch err
    fprintf('@@947:menulabel\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('movegui'); h();
    fprintf('@@948:movegui\tNOERROR\t\n');
catch err
    fprintf('@@948:movegui\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('msgbox'); h();
    fprintf('@@949:msgbox\tNOERROR\t\n');
catch err
    fprintf('@@949:msgbox\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('overobj'); h();
    fprintf('@@950:overobj\tNOERROR\t\n');
catch err
    fprintf('@@950:overobj\tCAUGHT\t%s\n', err.message);
end
