% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('odeexamples'); h();
    fprintf('@@253:odeexamples\tNOERROR\t\n');
catch err
    fprintf('@@253:odeexamples\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('odeJacobian'); h();
    fprintf('@@254:odeJacobian\tNOERROR\t\n');
catch err
    fprintf('@@254:odeJacobian\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('odeMassMatrix'); h();
    fprintf('@@255:odeMassMatrix\tNOERROR\t\n');
catch err
    fprintf('@@255:odeMassMatrix\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('odephas2'); h();
    fprintf('@@256:odephas2\tNOERROR\t\n');
catch err
    fprintf('@@256:odephas2\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('odephas3'); h();
    fprintf('@@257:odephas3\tNOERROR\t\n');
catch err
    fprintf('@@257:odephas3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('odeplot'); h();
    fprintf('@@258:odeplot\tNOERROR\t\n');
catch err
    fprintf('@@258:odeplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('odeprint'); h();
    fprintf('@@259:odeprint\tNOERROR\t\n');
catch err
    fprintf('@@259:odeprint\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('odeSensitivity'); h();
    fprintf('@@260:odeSensitivity\tNOERROR\t\n');
catch err
    fprintf('@@260:odeSensitivity\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('pdepe'); h();
    fprintf('@@261:pdepe\tNOERROR\t\n');
catch err
    fprintf('@@261:pdepe\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('pdeval'); h();
    fprintf('@@262:pdeval\tNOERROR\t\n');
catch err
    fprintf('@@262:pdeval\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('symvar'); h();
    fprintf('@@263:symvar\tNOERROR\t\n');
catch err
    fprintf('@@263:symvar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('addPath'); h();
    fprintf('@@264:addPath\tNOERROR\t\n');
catch err
    fprintf('@@264:addPath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('batchStartupOptionUsed'); h();
    fprintf('@@265:batchStartupOptionUsed\tNOERROR\t\n');
catch err
    fprintf('@@265:batchStartupOptionUsed\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bench'); h();
    fprintf('@@266:bench\tNOERROR\t\n');
catch err
    fprintf('@@266:bench\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('calllib'); h();
    fprintf('@@267:calllib\tNOERROR\t\n');
catch err
    fprintf('@@267:calllib\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('depfunprophelper'); h();
    fprintf('@@268:depfunprophelper\tNOERROR\t\n');
catch err
    fprintf('@@268:depfunprophelper\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('echo'); h();
    fprintf('@@269:echo\tNOERROR\t\n');
catch err
    fprintf('@@269:echo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('finfo'); h();
    fprintf('@@271:finfo\tNOERROR\t\n');
catch err
    fprintf('@@271:finfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('import'); h();
    fprintf('@@272:import\tNOERROR\t\n');
catch err
    fprintf('@@272:import\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('inmem'); h();
    fprintf('@@273:inmem\tNOERROR\t\n');
catch err
    fprintf('@@273:inmem\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaaddpath'); h();
    fprintf('@@275:javaaddpath\tNOERROR\t\n');
catch err
    fprintf('@@275:javaaddpath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaclasspath'); h();
    fprintf('@@276:javaclasspath\tNOERROR\t\n');
catch err
    fprintf('@@276:javaclasspath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javarmpath'); h();
    fprintf('@@277:javarmpath\tNOERROR\t\n');
catch err
    fprintf('@@277:javarmpath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('libfunctions'); h();
    fprintf('@@278:libfunctions\tNOERROR\t\n');
catch err
    fprintf('@@278:libfunctions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('libfunctionsview'); h();
    fprintf('@@279:libfunctionsview\tNOERROR\t\n');
catch err
    fprintf('@@279:libfunctionsview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('libisloaded'); h();
    fprintf('@@280:libisloaded\tNOERROR\t\n');
catch err
    fprintf('@@280:libisloaded\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('libpointer'); h();
    fprintf('@@281:libpointer\tNOERROR\t\n');
catch err
    fprintf('@@281:libpointer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('libstruct'); h();
    fprintf('@@282:libstruct\tNOERROR\t\n');
catch err
    fprintf('@@282:libstruct\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('loadlibrary'); h();
    fprintf('@@283:loadlibrary\tNOERROR\t\n');
catch err
    fprintf('@@283:loadlibrary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('logo'); h();
    fprintf('@@284:logo\tNOERROR\t\n');
catch err
    fprintf('@@284:logo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('matlab'); h();
    fprintf('@@285:matlab\tNOERROR\t\n');
catch err
    fprintf('@@285:matlab\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('matlabpath'); h();
    fprintf('@@286:matlabpath\tNOERROR\t\n');
catch err
    fprintf('@@286:matlabpath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('matlabRelease'); h();
    fprintf('@@287:matlabRelease\tNOERROR\t\n');
catch err
    fprintf('@@287:matlabRelease\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('membrane'); h();
    fprintf('@@288:membrane\tNOERROR\t\n');
catch err
    fprintf('@@288:membrane\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mexdebug'); h();
    fprintf('@@289:mexdebug\tNOERROR\t\n');
catch err
    fprintf('@@289:mexdebug\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('path2rc'); h();
    fprintf('@@290:path2rc\tNOERROR\t\n');
catch err
    fprintf('@@290:path2rc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('preferences'); h();
    fprintf('@@292:preferences\tNOERROR\t\n');
catch err
    fprintf('@@292:preferences\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('setmcrappkeys'); h();
    fprintf('@@294:setmcrappkeys\tNOERROR\t\n');
catch err
    fprintf('@@294:setmcrappkeys\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('syntax'); h();
    fprintf('@@295:syntax\tNOERROR\t\n');
catch err
    fprintf('@@295:syntax\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('toolboxdir'); h();
    fprintf('@@296:toolboxdir\tNOERROR\t\n');
catch err
    fprintf('@@296:toolboxdir\tCAUGHT\t%s\n', err.message);
end
