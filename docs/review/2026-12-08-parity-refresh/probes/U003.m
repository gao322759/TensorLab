% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('mdbfileonpath'); h();
    fprintf('@@87:mdbfileonpath\tNOERROR\t\n');
catch err
    fprintf('@@87:mdbfileonpath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mdbpublish'); h();
    fprintf('@@88:mdbpublish\tNOERROR\t\n');
catch err
    fprintf('@@88:mdbpublish\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mdbstatus'); h();
    fprintf('@@89:mdbstatus\tNOERROR\t\n');
catch err
    fprintf('@@89:mdbstatus\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mlint'); h();
    fprintf('@@90:mlint\tNOERROR\t\n');
catch err
    fprintf('@@90:mlint\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('movieview'); h();
    fprintf('@@91:movieview\tNOERROR\t\n');
catch err
    fprintf('@@91:movieview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('notebook'); h();
    fprintf('@@92:notebook\tNOERROR\t\n');
catch err
    fprintf('@@92:notebook\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('plotpickerfunc'); h();
    fprintf('@@94:plotpickerfunc\tNOERROR\t\n');
catch err
    fprintf('@@94:plotpickerfunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('profreport'); h();
    fprintf('@@95:profreport\tNOERROR\t\n');
catch err
    fprintf('@@95:profreport\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('profview'); h();
    fprintf('@@97:profview\tNOERROR\t\n');
catch err
    fprintf('@@97:profview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('projdumpmat'); h();
    fprintf('@@98:projdumpmat\tNOERROR\t\n');
catch err
    fprintf('@@98:projdumpmat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('publish'); h();
    fprintf('@@99:publish\tNOERROR\t\n');
catch err
    fprintf('@@99:publish\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('renameStructField'); h();
    fprintf('@@100:renameStructField\tNOERROR\t\n');
catch err
    fprintf('@@100:renameStructField\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('runreport'); h();
    fprintf('@@101:runreport\tNOERROR\t\n');
catch err
    fprintf('@@101:runreport\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('sharedplotfunc'); h();
    fprintf('@@102:sharedplotfunc\tNOERROR\t\n');
catch err
    fprintf('@@102:sharedplotfunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('snapnow'); h();
    fprintf('@@103:snapnow\tNOERROR\t\n');
catch err
    fprintf('@@103:snapnow\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('soundview'); h();
    fprintf('@@104:soundview\tNOERROR\t\n');
catch err
    fprintf('@@104:soundview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiimport'); h();
    fprintf('@@105:uiimport\tNOERROR\t\n');
catch err
    fprintf('@@105:uiimport\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('value2CustomFcn'); h();
    fprintf('@@106:value2CustomFcn\tNOERROR\t\n');
catch err
    fprintf('@@106:value2CustomFcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('workspace'); h();
    fprintf('@@107:workspace\tNOERROR\t\n');
catch err
    fprintf('@@107:workspace\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('workspacefunc'); h();
    fprintf('@@108:workspacefunc\tNOERROR\t\n');
catch err
    fprintf('@@108:workspacefunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rmpref'); h();
    fprintf('@@109:rmpref\tNOERROR\t\n');
catch err
    fprintf('@@109:rmpref\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('settings'); h();
    fprintf('@@110:settings\tNOERROR\t\n');
catch err
    fprintf('@@110:settings\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('codegen'); h();
    fprintf('@@111:codegen\tNOERROR\t\n');
catch err
    fprintf('@@111:codegen\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('license'); h();
    fprintf('@@112:license\tNOERROR\t\n');
catch err
    fprintf('@@112:license\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ver'); h();
    fprintf('@@114:ver\tNOERROR\t\n');
catch err
    fprintf('@@114:ver\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('addCustomPackageRepositoryConnection'); h();
    fprintf('@@115:addCustomPackageRepositoryConnection\tNOERROR\t\n');
catch err
    fprintf('@@115:addCustomPackageRepositoryConnection\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('groupfilter'); h();
    fprintf('@@116:groupfilter\tNOERROR\t\n');
catch err
    fprintf('@@116:groupfilter\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('grouptransform'); h();
    fprintf('@@117:grouptransform\tNOERROR\t\n');
catch err
    fprintf('@@117:grouptransform\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ischange'); h();
    fprintf('@@118:ischange\tNOERROR\t\n');
catch err
    fprintf('@@118:ischange\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('summary'); h();
    fprintf('@@119:summary\tNOERROR\t\n');
catch err
    fprintf('@@119:summary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('basicfitdatastat'); h();
    fprintf('@@120:basicfitdatastat\tNOERROR\t\n');
catch err
    fprintf('@@120:basicfitdatastat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('linkplotfunc'); h();
    fprintf('@@123:linkplotfunc\tNOERROR\t\n');
catch err
    fprintf('@@123:linkplotfunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('Backend'); h();
    fprintf('@@124:Backend\tNOERROR\t\n');
catch err
    fprintf('@@124:Backend\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('celldisp'); h();
    fprintf('@@125:celldisp\tNOERROR\t\n');
catch err
    fprintf('@@125:celldisp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cellplot'); h();
    fprintf('@@126:cellplot\tNOERROR\t\n');
catch err
    fprintf('@@126:cellplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('configureDictionary'); h();
    fprintf('@@127:configureDictionary\tNOERROR\t\n');
catch err
    fprintf('@@127:configureDictionary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('enumeration'); h();
    fprintf('@@128:enumeration\tNOERROR\t\n');
catch err
    fprintf('@@128:enumeration\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('eventfilter'); h();
    fprintf('@@129:eventfilter\tNOERROR\t\n');
catch err
    fprintf('@@129:eventfilter\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('events'); h();
    fprintf('@@130:events\tNOERROR\t\n');
catch err
    fprintf('@@130:events\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('eventtable'); h();
    fprintf('@@131:eventtable\tNOERROR\t\n');
catch err
    fprintf('@@131:eventtable\tCAUGHT\t%s\n', err.message);
end
