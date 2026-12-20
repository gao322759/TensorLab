% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('graf3d'); h();
    fprintf('@@172:graf3d\tNOERROR\t\n');
catch err
    fprintf('@@172:graf3d\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hndlaxis'); h();
    fprintf('@@173:hndlaxis\tNOERROR\t\n');
catch err
    fprintf('@@173:hndlaxis\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hndlgraf'); h();
    fprintf('@@174:hndlgraf\tNOERROR\t\n');
catch err
    fprintf('@@174:hndlgraf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hourlyPanelRadiation'); h();
    fprintf('@@175:hourlyPanelRadiation\tNOERROR\t\n');
catch err
    fprintf('@@175:hourlyPanelRadiation\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('humps'); h();
    fprintf('@@176:humps\tNOERROR\t\n');
catch err
    fprintf('@@176:humps\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imagedemo'); h();
    fprintf('@@177:imagedemo\tNOERROR\t\n');
catch err
    fprintf('@@177:imagedemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imageext'); h();
    fprintf('@@178:imageext\tNOERROR\t\n');
catch err
    fprintf('@@178:imageext\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imagesAndVideo'); h();
    fprintf('@@179:imagesAndVideo\tNOERROR\t\n');
catch err
    fprintf('@@179:imagesAndVideo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imtext'); h();
    fprintf('@@180:imtext\tNOERROR\t\n');
catch err
    fprintf('@@180:imtext\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('klein1'); h();
    fprintf('@@181:klein1\tNOERROR\t\n');
catch err
    fprintf('@@181:klein1\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('knot'); h();
    fprintf('@@182:knot\tNOERROR\t\n');
catch err
    fprintf('@@182:knot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('labeldtips'); h();
    fprintf('@@183:labeldtips\tNOERROR\t\n');
catch err
    fprintf('@@183:labeldtips\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('life'); h();
    fprintf('@@184:life\tNOERROR\t\n');
catch err
    fprintf('@@184:life\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('logodemo'); h();
    fprintf('@@185:logodemo\tNOERROR\t\n');
catch err
    fprintf('@@185:logodemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('makeshow'); h();
    fprintf('@@186:makeshow\tNOERROR\t\n');
catch err
    fprintf('@@186:makeshow\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('makevase'); h();
    fprintf('@@187:makevase\tNOERROR\t\n');
catch err
    fprintf('@@187:makevase\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('modes'); h();
    fprintf('@@188:modes\tNOERROR\t\n');
catch err
    fprintf('@@188:modes\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('penny'); h();
    fprintf('@@189:penny\tNOERROR\t\n');
catch err
    fprintf('@@189:penny\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('quivdemo'); h();
    fprintf('@@190:quivdemo\tNOERROR\t\n');
catch err
    fprintf('@@190:quivdemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('runAndTimeOps'); h();
    fprintf('@@191:runAndTimeOps\tNOERROR\t\n');
catch err
    fprintf('@@191:runAndTimeOps\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('solarCorrection'); h();
    fprintf('@@192:solarCorrection\tNOERROR\t\n');
catch err
    fprintf('@@192:solarCorrection\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('soma'); h();
    fprintf('@@193:soma\tNOERROR\t\n');
catch err
    fprintf('@@193:soma\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('somasols'); h();
    fprintf('@@194:somasols\tNOERROR\t\n');
catch err
    fprintf('@@194:somasols\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('spharm2'); h();
    fprintf('@@195:spharm2\tNOERROR\t\n');
catch err
    fprintf('@@195:spharm2\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('spiral'); h();
    fprintf('@@196:spiral\tNOERROR\t\n');
catch err
    fprintf('@@196:spiral\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('spypart'); h();
    fprintf('@@197:spypart\tNOERROR\t\n');
catch err
    fprintf('@@197:spypart\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ssdisp'); h();
    fprintf('@@198:ssdisp\tNOERROR\t\n');
catch err
    fprintf('@@198:ssdisp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('sshow'); h();
    fprintf('@@199:sshow\tNOERROR\t\n');
catch err
    fprintf('@@199:sshow\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ssinit'); h();
    fprintf('@@200:ssinit\tNOERROR\t\n');
catch err
    fprintf('@@200:ssinit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('sspause'); h();
    fprintf('@@201:sspause\tNOERROR\t\n');
catch err
    fprintf('@@201:sspause\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('superquad'); h();
    fprintf('@@202:superquad\tNOERROR\t\n');
catch err
    fprintf('@@202:superquad\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tabChangedCB'); h();
    fprintf('@@203:tabChangedCB\tNOERROR\t\n');
catch err
    fprintf('@@203:tabChangedCB\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('teapotdemo'); h();
    fprintf('@@204:teapotdemo\tNOERROR\t\n');
catch err
    fprintf('@@204:teapotdemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('teapotGeometry'); h();
    fprintf('@@205:teapotGeometry\tNOERROR\t\n');
catch err
    fprintf('@@205:teapotGeometry\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tori4'); h();
    fprintf('@@206:tori4\tNOERROR\t\n');
catch err
    fprintf('@@206:tori4\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('transpdemo'); h();
    fprintf('@@207:transpdemo\tNOERROR\t\n');
catch err
    fprintf('@@207:transpdemo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('travel'); h();
    fprintf('@@208:travel\tNOERROR\t\n');
catch err
    fprintf('@@208:travel\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('truss'); h();
    fprintf('@@209:truss\tNOERROR\t\n');
catch err
    fprintf('@@209:truss\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tube'); h();
    fprintf('@@210:tube\tNOERROR\t\n');
catch err
    fprintf('@@210:tube\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitabledemo'); h();
    fprintf('@@211:uitabledemo\tNOERROR\t\n');
catch err
    fprintf('@@211:uitabledemo\tCAUGHT\t%s\n', err.message);
end
