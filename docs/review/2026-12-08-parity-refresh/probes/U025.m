% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('uitoggletool'); h();
    fprintf('@@993:uitoggletool\tNOERROR\t\n');
catch err
    fprintf('@@993:uitoggletool\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitoolbar'); h();
    fprintf('@@994:uitoolbar\tNOERROR\t\n');
catch err
    fprintf('@@994:uitoolbar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitoolfactory'); h();
    fprintf('@@995:uitoolfactory\tNOERROR\t\n');
catch err
    fprintf('@@995:uitoolfactory\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiundo'); h();
    fprintf('@@996:uiundo\tNOERROR\t\n');
catch err
    fprintf('@@996:uiundo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiwait'); h();
    fprintf('@@997:uiwait\tNOERROR\t\n');
catch err
    fprintf('@@997:uiwait\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('usejavacomponent'); h();
    fprintf('@@998:usejavacomponent\tNOERROR\t\n');
catch err
    fprintf('@@998:usejavacomponent\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('viewmenufcn'); h();
    fprintf('@@999:viewmenufcn\tNOERROR\t\n');
catch err
    fprintf('@@999:viewmenufcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('warndlg'); h();
    fprintf('@@1002:warndlg\tNOERROR\t\n');
catch err
    fprintf('@@1002:warndlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('winmenu'); h();
    fprintf('@@1003:winmenu\tNOERROR\t\n');
catch err
    fprintf('@@1003:winmenu\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('wizard'); h();
    fprintf('@@1004:wizard\tNOERROR\t\n');
catch err
    fprintf('@@1004:wizard\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('actxcontrol'); h();
    fprintf('@@1005:actxcontrol\tNOERROR\t\n');
catch err
    fprintf('@@1005:actxcontrol\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('actxcontrolcreateproperty'); h();
    fprintf('@@1006:actxcontrolcreateproperty\tNOERROR\t\n');
catch err
    fprintf('@@1006:actxcontrolcreateproperty\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('actxcontrollist'); h();
    fprintf('@@1007:actxcontrollist\tNOERROR\t\n');
catch err
    fprintf('@@1007:actxcontrollist\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('actxcontrolselect'); h();
    fprintf('@@1008:actxcontrolselect\tNOERROR\t\n');
catch err
    fprintf('@@1008:actxcontrolselect\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('actxGetRunningServer'); h();
    fprintf('@@1009:actxGetRunningServer\tNOERROR\t\n');
catch err
    fprintf('@@1009:actxGetRunningServer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('actxserver'); h();
    fprintf('@@1010:actxserver\tNOERROR\t\n');
catch err
    fprintf('@@1010:actxserver\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('comserver'); h();
    fprintf('@@1011:comserver\tNOERROR\t\n');
catch err
    fprintf('@@1011:comserver\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ddeadv'); h();
    fprintf('@@1012:ddeadv\tNOERROR\t\n');
catch err
    fprintf('@@1012:ddeadv\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ddeexec'); h();
    fprintf('@@1013:ddeexec\tNOERROR\t\n');
catch err
    fprintf('@@1013:ddeexec\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ddeinit'); h();
    fprintf('@@1014:ddeinit\tNOERROR\t\n');
catch err
    fprintf('@@1014:ddeinit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ddepoke'); h();
    fprintf('@@1015:ddepoke\tNOERROR\t\n');
catch err
    fprintf('@@1015:ddepoke\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ddereq'); h();
    fprintf('@@1016:ddereq\tNOERROR\t\n');
catch err
    fprintf('@@1016:ddereq\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ddeterm'); h();
    fprintf('@@1017:ddeterm\tNOERROR\t\n');
catch err
    fprintf('@@1017:ddeterm\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ddeunadv'); h();
    fprintf('@@1018:ddeunadv\tNOERROR\t\n');
catch err
    fprintf('@@1018:ddeunadv\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('enableservice'); h();
    fprintf('@@1019:enableservice\tNOERROR\t\n');
catch err
    fprintf('@@1019:enableservice\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('eventlisteners'); h();
    fprintf('@@1020:eventlisteners\tNOERROR\t\n');
catch err
    fprintf('@@1020:eventlisteners\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isevent'); h();
    fprintf('@@1021:isevent\tNOERROR\t\n');
catch err
    fprintf('@@1021:isevent\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('registerevent'); h();
    fprintf('@@1022:registerevent\tNOERROR\t\n');
catch err
    fprintf('@@1022:registerevent\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('regmatlabserver'); h();
    fprintf('@@1023:regmatlabserver\tNOERROR\t\n');
catch err
    fprintf('@@1023:regmatlabserver\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('unregisterallevents'); h();
    fprintf('@@1024:unregisterallevents\tNOERROR\t\n');
catch err
    fprintf('@@1024:unregisterallevents\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('unregisterevent'); h();
    fprintf('@@1025:unregisterevent\tNOERROR\t\n');
catch err
    fprintf('@@1025:unregisterevent\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('xslt'); h();
    fprintf('@@1027:xslt\tNOERROR\t\n');
catch err
    fprintf('@@1027:xslt\tCAUGHT\t%s\n', err.message);
end
