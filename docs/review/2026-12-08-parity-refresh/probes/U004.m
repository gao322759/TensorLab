% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('formattedDisplayText'); h();
    fprintf('@@132:formattedDisplayText\tNOERROR\t\n');
catch err
    fprintf('@@132:formattedDisplayText\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('function_handle'); h();
    fprintf('@@133:function_handle\tNOERROR\t\n');
catch err
    fprintf('@@133:function_handle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('inferiorto'); h();
    fprintf('@@134:inferiorto\tNOERROR\t\n');
catch err
    fprintf('@@134:inferiorto\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaArray'); h();
    fprintf('@@135:javaArray\tNOERROR\t\n');
catch err
    fprintf('@@135:javaArray\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaMethod'); h();
    fprintf('@@136:javaMethod\tNOERROR\t\n');
catch err
    fprintf('@@136:javaMethod\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaMethodEDT'); h();
    fprintf('@@137:javaMethodEDT\tNOERROR\t\n');
catch err
    fprintf('@@137:javaMethodEDT\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaObject'); h();
    fprintf('@@138:javaObject\tNOERROR\t\n');
catch err
    fprintf('@@138:javaObject\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaObjectEDT'); h();
    fprintf('@@139:javaObjectEDT\tNOERROR\t\n');
catch err
    fprintf('@@139:javaObjectEDT\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('keyHash'); h();
    fprintf('@@140:keyHash\tNOERROR\t\n');
catch err
    fprintf('@@140:keyHash\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('keyMatch'); h();
    fprintf('@@141:keyMatch\tNOERROR\t\n');
catch err
    fprintf('@@141:keyMatch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('leapseconds'); h();
    fprintf('@@142:leapseconds\tNOERROR\t\n');
catch err
    fprintf('@@142:leapseconds\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('methods'); h();
    fprintf('@@143:methods\tNOERROR\t\n');
catch err
    fprintf('@@143:methods\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('methodsview'); h();
    fprintf('@@144:methodsview\tNOERROR\t\n');
catch err
    fprintf('@@144:methodsview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('NaT'); h();
    fprintf('@@145:NaT\tNOERROR\t\n');
catch err
    fprintf('@@145:NaT\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('properties'); h();
    fprintf('@@146:properties\tNOERROR\t\n');
catch err
    fprintf('@@146:properties\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('superiorto'); h();
    fprintf('@@147:superiorto\tNOERROR\t\n');
catch err
    fprintf('@@147:superiorto\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('timeseries2timetable'); h();
    fprintf('@@148:timeseries2timetable\tNOERROR\t\n');
catch err
    fprintf('@@148:timeseries2timetable\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('timezones'); h();
    fprintf('@@149:timezones\tNOERROR\t\n');
catch err
    fprintf('@@149:timezones\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ts2timetable'); h();
    fprintf('@@150:ts2timetable\tNOERROR\t\n');
catch err
    fprintf('@@150:ts2timetable\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('withtol'); h();
    fprintf('@@151:withtol\tNOERROR\t\n');
catch err
    fprintf('@@151:withtol\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ageCheckCB'); h();
    fprintf('@@152:ageCheckCB\tNOERROR\t\n');
catch err
    fprintf('@@152:ageCheckCB\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('AgeVerificationCallback'); h();
    fprintf('@@153:AgeVerificationCallback\tNOERROR\t\n');
catch err
    fprintf('@@153:AgeVerificationCallback\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ardemo'); h();
    fprintf('@@154:ardemo\tNOERROR\t\n');
catch err
    fprintf('@@154:ardemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bucky'); h();
    fprintf('@@155:bucky\tNOERROR\t\n');
catch err
    fprintf('@@155:bucky\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('codec'); h();
    fprintf('@@156:codec\tNOERROR\t\n');
catch err
    fprintf('@@156:codec\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cplxdemo'); h();
    fprintf('@@157:cplxdemo\tNOERROR\t\n');
catch err
    fprintf('@@157:cplxdemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cplxgrid'); h();
    fprintf('@@158:cplxgrid\tNOERROR\t\n');
catch err
    fprintf('@@158:cplxgrid\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cplxmap'); h();
    fprintf('@@159:cplxmap\tNOERROR\t\n');
catch err
    fprintf('@@159:cplxmap\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cplxroot'); h();
    fprintf('@@160:cplxroot\tNOERROR\t\n');
catch err
    fprintf('@@160:cplxroot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cruller'); h();
    fprintf('@@161:cruller\tNOERROR\t\n');
catch err
    fprintf('@@161:cruller\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dongarra'); h();
    fprintf('@@162:dongarra\tNOERROR\t\n');
catch err
    fprintf('@@162:dongarra\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('earthmap'); h();
    fprintf('@@163:earthmap\tNOERROR\t\n');
catch err
    fprintf('@@163:earthmap\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('evalmcw'); h();
    fprintf('@@164:evalmcw\tNOERROR\t\n');
catch err
    fprintf('@@164:evalmcw\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fibodemo'); h();
    fprintf('@@165:fibodemo\tNOERROR\t\n');
catch err
    fprintf('@@165:fibodemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fifteen'); h();
    fprintf('@@166:fifteen\tNOERROR\t\n');
catch err
    fprintf('@@166:fifteen\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fitfun'); h();
    fprintf('@@167:fitfun\tNOERROR\t\n');
catch err
    fprintf('@@167:fitfun\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fitoutputfun'); h();
    fprintf('@@168:fitoutputfun\tNOERROR\t\n');
catch err
    fprintf('@@168:fitoutputfun\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('flow'); h();
    fprintf('@@169:flow\tNOERROR\t\n');
catch err
    fprintf('@@169:flow\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('graf2d'); h();
    fprintf('@@170:graf2d\tNOERROR\t\n');
catch err
    fprintf('@@170:graf2d\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('graf2d2'); h();
    fprintf('@@171:graf2d2\tNOERROR\t\n');
catch err
    fprintf('@@171:graf2d2\tCAUGHT\t%s\n', err.message);
end
