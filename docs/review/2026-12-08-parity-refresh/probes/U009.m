% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('camzoom'); h();
    fprintf('@@338:camzoom\tNOERROR\t\n');
catch err
    fprintf('@@338:camzoom\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('capturescreen'); h();
    fprintf('@@339:capturescreen\tNOERROR\t\n');
catch err
    fprintf('@@339:capturescreen\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('clabel'); h();
    fprintf('@@340:clabel\tNOERROR\t\n');
catch err
    fprintf('@@340:clabel\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('closereq'); h();
    fprintf('@@341:closereq\tNOERROR\t\n');
catch err
    fprintf('@@341:closereq\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cmapeditor'); h();
    fprintf('@@342:cmapeditor\tNOERROR\t\n');
catch err
    fprintf('@@342:cmapeditor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cmpermute'); h();
    fprintf('@@343:cmpermute\tNOERROR\t\n');
catch err
    fprintf('@@343:cmpermute\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('colordef'); h();
    fprintf('@@344:colordef\tNOERROR\t\n');
catch err
    fprintf('@@344:colordef\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('colormapeditor'); h();
    fprintf('@@345:colormapeditor\tNOERROR\t\n');
catch err
    fprintf('@@345:colormapeditor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('colormaplist'); h();
    fprintf('@@346:colormaplist\tNOERROR\t\n');
catch err
    fprintf('@@346:colormaplist\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('colornone'); h();
    fprintf('@@347:colornone\tNOERROR\t\n');
catch err
    fprintf('@@347:colornone\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('colstyle'); h();
    fprintf('@@348:colstyle\tNOERROR\t\n');
catch err
    fprintf('@@348:colstyle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('comet'); h();
    fprintf('@@349:comet\tNOERROR\t\n');
catch err
    fprintf('@@349:comet\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('comet3'); h();
    fprintf('@@350:comet3\tNOERROR\t\n');
catch err
    fprintf('@@350:comet3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('compass'); h();
    fprintf('@@351:compass\tNOERROR\t\n');
catch err
    fprintf('@@351:compass\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('compassplot'); h();
    fprintf('@@352:compassplot\tNOERROR\t\n');
catch err
    fprintf('@@352:compassplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('coneplot'); h();
    fprintf('@@353:coneplot\tNOERROR\t\n');
catch err
    fprintf('@@353:coneplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('constantplane'); h();
    fprintf('@@354:constantplane\tNOERROR\t\n');
catch err
    fprintf('@@354:constantplane\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('contourc'); h();
    fprintf('@@355:contourc\tNOERROR\t\n');
catch err
    fprintf('@@355:contourc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('contours'); h();
    fprintf('@@356:contours\tNOERROR\t\n');
catch err
    fprintf('@@356:contours\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('contourslice'); h();
    fprintf('@@357:contourslice\tNOERROR\t\n');
catch err
    fprintf('@@357:contourslice\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('contrast'); h();
    fprintf('@@358:contrast\tNOERROR\t\n');
catch err
    fprintf('@@358:contrast\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('copygraphics'); h();
    fprintf('@@359:copygraphics\tNOERROR\t\n');
catch err
    fprintf('@@359:copygraphics\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('copyoptionsfcn'); h();
    fprintf('@@360:copyoptionsfcn\tNOERROR\t\n');
catch err
    fprintf('@@360:copyoptionsfcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('curl'); h();
    fprintf('@@361:curl\tNOERROR\t\n');
catch err
    fprintf('@@361:curl\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cylinder'); h();
    fprintf('@@362:cylinder\tNOERROR\t\n');
catch err
    fprintf('@@362:cylinder\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('datachildren'); h();
    fprintf('@@363:datachildren\tNOERROR\t\n');
catch err
    fprintf('@@363:datachildren\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('datatip'); h();
    fprintf('@@364:datatip\tNOERROR\t\n');
catch err
    fprintf('@@364:datatip\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dataTipInteraction'); h();
    fprintf('@@365:dataTipInteraction\tNOERROR\t\n');
catch err
    fprintf('@@365:dataTipInteraction\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dateTickPicker'); h();
    fprintf('@@366:dateTickPicker\tNOERROR\t\n');
catch err
    fprintf('@@366:dateTickPicker\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('datetickstr'); h();
    fprintf('@@367:datetickstr\tNOERROR\t\n');
catch err
    fprintf('@@367:datetickstr\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('defaulterrorcallback'); h();
    fprintf('@@368:defaulterrorcallback\tNOERROR\t\n');
catch err
    fprintf('@@368:defaulterrorcallback\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('defaultItemHitCallback'); h();
    fprintf('@@369:defaultItemHitCallback\tNOERROR\t\n');
catch err
    fprintf('@@369:defaultItemHitCallback\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('deselectall'); h();
    fprintf('@@370:deselectall\tNOERROR\t\n');
catch err
    fprintf('@@370:deselectall\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('diffuse'); h();
    fprintf('@@371:diffuse\tNOERROR\t\n');
catch err
    fprintf('@@371:diffuse\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('disableDefaultInteractivity'); h();
    fprintf('@@372:disableDefaultInteractivity\tNOERROR\t\n');
catch err
    fprintf('@@372:disableDefaultInteractivity\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('divergence'); h();
    fprintf('@@373:divergence\tNOERROR\t\n');
catch err
    fprintf('@@373:divergence\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('doclick'); h();
    fprintf('@@374:doclick\tNOERROR\t\n');
catch err
    fprintf('@@374:doclick\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dokeypress'); h();
    fprintf('@@375:dokeypress\tNOERROR\t\n');
catch err
    fprintf('@@375:dokeypress\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('domymenu'); h();
    fprintf('@@376:domymenu\tNOERROR\t\n');
catch err
    fprintf('@@376:domymenu\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('donutchart'); h();
    fprintf('@@377:donutchart\tNOERROR\t\n');
catch err
    fprintf('@@377:donutchart\tCAUGHT\t%s\n', err.message);
end
