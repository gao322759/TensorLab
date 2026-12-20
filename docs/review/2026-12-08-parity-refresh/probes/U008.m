% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('unloadlibrary'); h();
    fprintf('@@298:unloadlibrary\tNOERROR\t\n');
catch err
    fprintf('@@298:unloadlibrary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('usejava'); h();
    fprintf('@@299:usejava\tNOERROR\t\n');
catch err
    fprintf('@@299:usejava\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gitclone'); h();
    fprintf('@@300:gitclone\tNOERROR\t\n');
catch err
    fprintf('@@300:gitclone\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gitinit'); h();
    fprintf('@@301:gitinit\tNOERROR\t\n');
catch err
    fprintf('@@301:gitinit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gitrepo'); h();
    fprintf('@@302:gitrepo\tNOERROR\t\n');
catch err
    fprintf('@@302:gitrepo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('abyss'); h();
    fprintf('@@303:abyss\tNOERROR\t\n');
catch err
    fprintf('@@303:abyss\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('adddatadlg'); h();
    fprintf('@@304:adddatadlg\tNOERROR\t\n');
catch err
    fprintf('@@304:adddatadlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('addsubplot'); h();
    fprintf('@@305:addsubplot\tNOERROR\t\n');
catch err
    fprintf('@@305:addsubplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('addToolbarExplorationButtons'); h();
    fprintf('@@306:addToolbarExplorationButtons\tNOERROR\t\n');
catch err
    fprintf('@@306:addToolbarExplorationButtons\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('alim'); h();
    fprintf('@@307:alim\tNOERROR\t\n');
catch err
    fprintf('@@307:alim\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('alpha'); h();
    fprintf('@@308:alpha\tNOERROR\t\n');
catch err
    fprintf('@@308:alpha\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('alphamap'); h();
    fprintf('@@309:alphamap\tNOERROR\t\n');
catch err
    fprintf('@@309:alphamap\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('annotation'); h();
    fprintf('@@310:annotation\tNOERROR\t\n');
catch err
    fprintf('@@310:annotation\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('axescheck'); h();
    fprintf('@@311:axescheck\tNOERROR\t\n');
catch err
    fprintf('@@311:axescheck\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('axtoolbar'); h();
    fprintf('@@312:axtoolbar\tNOERROR\t\n');
catch err
    fprintf('@@312:axtoolbar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('axtoolbarbtn'); h();
    fprintf('@@313:axtoolbarbtn\tNOERROR\t\n');
catch err
    fprintf('@@313:axtoolbarbtn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bar3'); h();
    fprintf('@@314:bar3\tNOERROR\t\n');
catch err
    fprintf('@@314:bar3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bar3h'); h();
    fprintf('@@315:bar3h\tNOERROR\t\n');
catch err
    fprintf('@@315:bar3h\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('boxchart'); h();
    fprintf('@@316:boxchart\tNOERROR\t\n');
catch err
    fprintf('@@316:boxchart\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bubblechart'); h();
    fprintf('@@317:bubblechart\tNOERROR\t\n');
catch err
    fprintf('@@317:bubblechart\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bubblechart3'); h();
    fprintf('@@318:bubblechart3\tNOERROR\t\n');
catch err
    fprintf('@@318:bubblechart3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bubblecloud'); h();
    fprintf('@@319:bubblecloud\tNOERROR\t\n');
catch err
    fprintf('@@319:bubblecloud\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bubblelegend'); h();
    fprintf('@@320:bubblelegend\tNOERROR\t\n');
catch err
    fprintf('@@320:bubblelegend\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bubblelim'); h();
    fprintf('@@321:bubblelim\tNOERROR\t\n');
catch err
    fprintf('@@321:bubblelim\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bubblesize'); h();
    fprintf('@@322:bubblesize\tNOERROR\t\n');
catch err
    fprintf('@@322:bubblesize\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bwcontr'); h();
    fprintf('@@323:bwcontr\tNOERROR\t\n');
catch err
    fprintf('@@323:bwcontr\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camdolly'); h();
    fprintf('@@324:camdolly\tNOERROR\t\n');
catch err
    fprintf('@@324:camdolly\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cameramenu'); h();
    fprintf('@@325:cameramenu\tNOERROR\t\n');
catch err
    fprintf('@@325:cameramenu\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cameratoolbar'); h();
    fprintf('@@326:cameratoolbar\tNOERROR\t\n');
catch err
    fprintf('@@326:cameratoolbar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camlight'); h();
    fprintf('@@327:camlight\tNOERROR\t\n');
catch err
    fprintf('@@327:camlight\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camlookat'); h();
    fprintf('@@328:camlookat\tNOERROR\t\n');
catch err
    fprintf('@@328:camlookat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camorbit'); h();
    fprintf('@@329:camorbit\tNOERROR\t\n');
catch err
    fprintf('@@329:camorbit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('campan'); h();
    fprintf('@@330:campan\tNOERROR\t\n');
catch err
    fprintf('@@330:campan\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('campos'); h();
    fprintf('@@331:campos\tNOERROR\t\n');
catch err
    fprintf('@@331:campos\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camproj'); h();
    fprintf('@@332:camproj\tNOERROR\t\n');
catch err
    fprintf('@@332:camproj\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camroll'); h();
    fprintf('@@333:camroll\tNOERROR\t\n');
catch err
    fprintf('@@333:camroll\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camrotate'); h();
    fprintf('@@334:camrotate\tNOERROR\t\n');
catch err
    fprintf('@@334:camrotate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camtarget'); h();
    fprintf('@@335:camtarget\tNOERROR\t\n');
catch err
    fprintf('@@335:camtarget\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camup'); h();
    fprintf('@@336:camup\tNOERROR\t\n');
catch err
    fprintf('@@336:camup\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('camva'); h();
    fprintf('@@337:camva\tNOERROR\t\n');
catch err
    fprintf('@@337:camva\tCAUGHT\t%s\n', err.message);
end
