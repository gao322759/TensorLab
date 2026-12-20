% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('innerNamespaces'); h();
    fprintf('@@0:innerNamespaces\tNOERROR\t\n');
catch err
    fprintf('@@0:innerNamespaces\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('namespaceClasses'); h();
    fprintf('@@1:namespaceClasses\tNOERROR\t\n');
catch err
    fprintf('@@1:namespaceClasses\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('namespaceFunctions'); h();
    fprintf('@@2:namespaceFunctions\tNOERROR\t\n');
catch err
    fprintf('@@2:namespaceFunctions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('pystringarray'); h();
    fprintf('@@3:pystringarray\tNOERROR\t\n');
catch err
    fprintf('@@3:pystringarray\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('restFunctionServices'); h();
    fprintf('@@4:restFunctionServices\tNOERROR\t\n');
catch err
    fprintf('@@4:restFunctionServices\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('appdesigner'); h();
    fprintf('@@5:appdesigner\tNOERROR\t\n');
catch err
    fprintf('@@5:appdesigner\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('convertToGUIDECallbackArguments'); h();
    fprintf('@@6:convertToGUIDECallbackArguments\tNOERROR\t\n');
catch err
    fprintf('@@6:convertToGUIDECallbackArguments\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mlappfinfo'); h();
    fprintf('@@7:mlappfinfo\tNOERROR\t\n');
catch err
    fprintf('@@7:mlappfinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mlappinstallfinfo'); h();
    fprintf('@@8:mlappinstallfinfo\tNOERROR\t\n');
catch err
    fprintf('@@8:mlappinstallfinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('audiodevinfo'); h();
    fprintf('@@9:audiodevinfo\tNOERROR\t\n');
catch err
    fprintf('@@9:audiodevinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('audiodevreset'); h();
    fprintf('@@10:audiodevreset\tNOERROR\t\n');
catch err
    fprintf('@@10:audiodevreset\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('audiouniquename'); h();
    fprintf('@@13:audiouniquename\tNOERROR\t\n');
catch err
    fprintf('@@13:audiouniquename\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('avgate'); h();
    fprintf('@@14:avgate\tNOERROR\t\n');
catch err
    fprintf('@@14:avgate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('prefspanel'); h();
    fprintf('@@15:prefspanel\tNOERROR\t\n');
catch err
    fprintf('@@15:prefspanel\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('sonify'); h();
    fprintf('@@16:sonify\tNOERROR\t\n');
catch err
    fprintf('@@16:sonify\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('VideoReader'); h();
    fprintf('@@17:VideoReader\tNOERROR\t\n');
catch err
    fprintf('@@17:VideoReader\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('VideoWriter'); h();
    fprintf('@@18:VideoWriter\tNOERROR\t\n');
catch err
    fprintf('@@18:VideoWriter\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getSecret'); h();
    fprintf('@@19:getSecret\tNOERROR\t\n');
catch err
    fprintf('@@19:getSecret\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getSecretMetadata'); h();
    fprintf('@@20:getSecretMetadata\tNOERROR\t\n');
catch err
    fprintf('@@20:getSecretMetadata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('importSecrets'); h();
    fprintf('@@21:importSecrets\tNOERROR\t\n');
catch err
    fprintf('@@21:importSecrets\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isSecret'); h();
    fprintf('@@22:isSecret\tNOERROR\t\n');
catch err
    fprintf('@@22:isSecret\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('listSecrets'); h();
    fprintf('@@23:listSecrets\tNOERROR\t\n');
catch err
    fprintf('@@23:listSecrets\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('removeSecret'); h();
    fprintf('@@24:removeSecret\tNOERROR\t\n');
catch err
    fprintf('@@24:removeSecret\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('removeSecretMetadata'); h();
    fprintf('@@25:removeSecretMetadata\tNOERROR\t\n');
catch err
    fprintf('@@25:removeSecretMetadata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('renameSecret'); h();
    fprintf('@@26:renameSecret\tNOERROR\t\n');
catch err
    fprintf('@@26:renameSecret\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('secretID'); h();
    fprintf('@@27:secretID\tNOERROR\t\n');
catch err
    fprintf('@@27:secretID\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('setSecret'); h();
    fprintf('@@28:setSecret\tNOERROR\t\n');
catch err
    fprintf('@@28:setSecret\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('setSecretMetadata'); h();
    fprintf('@@29:setSecretMetadata\tNOERROR\t\n');
catch err
    fprintf('@@29:setSecretMetadata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('istall'); h();
    fprintf('@@30:istall\tNOERROR\t\n');
catch err
    fprintf('@@30:istall\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tallrng'); h();
    fprintf('@@31:tallrng\tNOERROR\t\n');
catch err
    fprintf('@@31:tallrng\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bluetooth'); h();
    fprintf('@@32:bluetooth\tNOERROR\t\n');
catch err
    fprintf('@@32:bluetooth\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bluetoothlist'); h();
    fprintf('@@33:bluetoothlist\tNOERROR\t\n');
catch err
    fprintf('@@33:bluetoothlist\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('buildplan'); h();
    fprintf('@@34:buildplan\tNOERROR\t\n');
catch err
    fprintf('@@34:buildplan\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('buildtool'); h();
    fprintf('@@35:buildtool\tNOERROR\t\n');
catch err
    fprintf('@@35:buildtool\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezcontour'); h();
    fprintf('@@36:ezcontour\tNOERROR\t\n');
catch err
    fprintf('@@36:ezcontour\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezcontourf'); h();
    fprintf('@@37:ezcontourf\tNOERROR\t\n');
catch err
    fprintf('@@37:ezcontourf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezgraph3'); h();
    fprintf('@@38:ezgraph3\tNOERROR\t\n');
catch err
    fprintf('@@38:ezgraph3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezmesh'); h();
    fprintf('@@39:ezmesh\tNOERROR\t\n');
catch err
    fprintf('@@39:ezmesh\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezmeshc'); h();
    fprintf('@@40:ezmeshc\tNOERROR\t\n');
catch err
    fprintf('@@40:ezmeshc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ezplot'); h();
    fprintf('@@41:ezplot\tNOERROR\t\n');
catch err
    fprintf('@@41:ezplot\tCAUGHT\t%s\n', err.message);
end
