% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('getobj'); h();
    fprintf('@@418:getobj\tNOERROR\t\n');
catch err
    fprintf('@@418:getobj\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getorcreateobj'); h();
    fprintf('@@419:getorcreateobj\tNOERROR\t\n');
catch err
    fprintf('@@419:getorcreateobj\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getplotbrowserproptable'); h();
    fprintf('@@420:getplotbrowserproptable\tNOERROR\t\n');
catch err
    fprintf('@@420:getplotbrowserproptable\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getplottool'); h();
    fprintf('@@421:getplottool\tNOERROR\t\n');
catch err
    fprintf('@@421:getplottool\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getprinttemplate'); h();
    fprintf('@@422:getprinttemplate\tNOERROR\t\n');
catch err
    fprintf('@@422:getprinttemplate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getscribecontextmenu'); h();
    fprintf('@@423:getscribecontextmenu\tNOERROR\t\n');
catch err
    fprintf('@@423:getscribecontextmenu\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getscribeobjectdata'); h();
    fprintf('@@424:getscribeobjectdata\tNOERROR\t\n');
catch err
    fprintf('@@424:getscribeobjectdata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('getselectobjects'); h();
    fprintf('@@425:getselectobjects\tNOERROR\t\n');
catch err
    fprintf('@@425:getselectobjects\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gplot'); h();
    fprintf('@@426:gplot\tNOERROR\t\n');
catch err
    fprintf('@@426:gplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('graymon'); h();
    fprintf('@@427:graymon\tNOERROR\t\n');
catch err
    fprintf('@@427:graymon\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hasbehavior'); h();
    fprintf('@@429:hasbehavior\tNOERROR\t\n');
catch err
    fprintf('@@429:hasbehavior\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hex2rgb'); h();
    fprintf('@@430:hex2rgb\tNOERROR\t\n');
catch err
    fprintf('@@430:hex2rgb\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgaddbehavior'); h();
    fprintf('@@431:hgaddbehavior\tNOERROR\t\n');
catch err
    fprintf('@@431:hgaddbehavior\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgbehaviorfactory'); h();
    fprintf('@@432:hgbehaviorfactory\tNOERROR\t\n');
catch err
    fprintf('@@432:hgbehaviorfactory\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgclose'); h();
    fprintf('@@433:hgclose\tNOERROR\t\n');
catch err
    fprintf('@@433:hgclose\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgconvertunits'); h();
    fprintf('@@434:hgconvertunits\tNOERROR\t\n');
catch err
    fprintf('@@434:hgconvertunits\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgdisp'); h();
    fprintf('@@435:hgdisp\tNOERROR\t\n');
catch err
    fprintf('@@435:hgdisp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgexport'); h();
    fprintf('@@436:hgexport\tNOERROR\t\n');
catch err
    fprintf('@@436:hgexport\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgfeval'); h();
    fprintf('@@437:hgfeval\tNOERROR\t\n');
catch err
    fprintf('@@437:hgfeval\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hggetbehavior'); h();
    fprintf('@@438:hggetbehavior\tNOERROR\t\n');
catch err
    fprintf('@@438:hggetbehavior\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hggetdisp'); h();
    fprintf('@@439:hggetdisp\tNOERROR\t\n');
catch err
    fprintf('@@439:hggetdisp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hggroup'); h();
    fprintf('@@440:hggroup\tNOERROR\t\n');
catch err
    fprintf('@@440:hggroup\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgrc'); h();
    fprintf('@@441:hgrc\tNOERROR\t\n');
catch err
    fprintf('@@441:hgrc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgsetdisp'); h();
    fprintf('@@442:hgsetdisp\tNOERROR\t\n');
catch err
    fprintf('@@442:hgsetdisp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hgtransform'); h();
    fprintf('@@443:hgtransform\tNOERROR\t\n');
catch err
    fprintf('@@443:hgtransform\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('im2java'); h();
    fprintf('@@444:im2java\tNOERROR\t\n');
catch err
    fprintf('@@444:im2java\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imapprox'); h();
    fprintf('@@445:imapprox\tNOERROR\t\n');
catch err
    fprintf('@@445:imapprox\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('interpstreamspeed'); h();
    fprintf('@@446:interpstreamspeed\tNOERROR\t\n');
catch err
    fprintf('@@446:interpstreamspeed\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('is2D'); h();
    fprintf('@@447:is2D\tNOERROR\t\n');
catch err
    fprintf('@@447:is2D\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isappdata'); h();
    fprintf('@@448:isappdata\tNOERROR\t\n');
catch err
    fprintf('@@448:isappdata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ishghandle'); h();
    fprintf('@@449:ishghandle\tNOERROR\t\n');
catch err
    fprintf('@@449:ishghandle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ishold'); h();
    fprintf('@@450:ishold\tNOERROR\t\n');
catch err
    fprintf('@@450:ishold\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isocaps'); h();
    fprintf('@@451:isocaps\tNOERROR\t\n');
catch err
    fprintf('@@451:isocaps\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isocolors'); h();
    fprintf('@@452:isocolors\tNOERROR\t\n');
catch err
    fprintf('@@452:isocolors\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isonormals'); h();
    fprintf('@@453:isonormals\tNOERROR\t\n');
catch err
    fprintf('@@453:isonormals\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isosurface'); h();
    fprintf('@@454:isosurface\tNOERROR\t\n');
catch err
    fprintf('@@454:isosurface\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isplotchild'); h();
    fprintf('@@455:isplotchild\tNOERROR\t\n');
catch err
    fprintf('@@455:isplotchild\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaAddLsnrsToFigure'); h();
    fprintf('@@456:javaAddLsnrsToFigure\tNOERROR\t\n');
catch err
    fprintf('@@456:javaAddLsnrsToFigure\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('javaGetHandles'); h();
    fprintf('@@457:javaGetHandles\tNOERROR\t\n');
catch err
    fprintf('@@457:javaGetHandles\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('jpropeditutils'); h();
    fprintf('@@458:jpropeditutils\tNOERROR\t\n');
catch err
    fprintf('@@458:jpropeditutils\tCAUGHT\t%s\n', err.message);
end
