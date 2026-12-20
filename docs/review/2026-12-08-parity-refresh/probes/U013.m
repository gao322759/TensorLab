% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('plottools'); h();
    fprintf('@@499:plottools\tNOERROR\t\n');
catch err
    fprintf('@@499:plottools\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('PlottoolsSettings'); h();
    fprintf('@@500:PlottoolsSettings\tNOERROR\t\n');
catch err
    fprintf('@@500:PlottoolsSettings\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('plotutils'); h();
    fprintf('@@501:plotutils\tNOERROR\t\n');
catch err
    fprintf('@@501:plotutils\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('polar'); h();
    fprintf('@@502:polar\tNOERROR\t\n');
catch err
    fprintf('@@502:polar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('polaraxes'); h();
    fprintf('@@503:polaraxes\tNOERROR\t\n');
catch err
    fprintf('@@503:polaraxes\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('polarbubblechart'); h();
    fprintf('@@504:polarbubblechart\tNOERROR\t\n');
catch err
    fprintf('@@504:polarbubblechart\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('polarregion'); h();
    fprintf('@@505:polarregion\tNOERROR\t\n');
catch err
    fprintf('@@505:polarregion\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('prepdrag'); h();
    fprintf('@@506:prepdrag\tNOERROR\t\n');
catch err
    fprintf('@@506:prepdrag\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('printjob'); h();
    fprintf('@@508:printjob\tNOERROR\t\n');
catch err
    fprintf('@@508:printjob\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('printpreview'); h();
    fprintf('@@509:printpreview\tNOERROR\t\n');
catch err
    fprintf('@@509:printpreview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('printtables'); h();
    fprintf('@@510:printtables\tNOERROR\t\n');
catch err
    fprintf('@@510:printtables\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('printtemplate'); h();
    fprintf('@@511:printtemplate\tNOERROR\t\n');
catch err
    fprintf('@@511:printtemplate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('propertyeditor'); h();
    fprintf('@@512:propertyeditor\tNOERROR\t\n');
catch err
    fprintf('@@512:propertyeditor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('putdowntext'); h();
    fprintf('@@513:putdowntext\tNOERROR\t\n');
catch err
    fprintf('@@513:putdowntext\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('radiusregion'); h();
    fprintf('@@514:radiusregion\tNOERROR\t\n');
catch err
    fprintf('@@514:radiusregion\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('raincloudplot'); h();
    fprintf('@@515:raincloudplot\tNOERROR\t\n');
catch err
    fprintf('@@515:raincloudplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rectangle'); h();
    fprintf('@@517:rectangle\tNOERROR\t\n');
catch err
    fprintf('@@517:rectangle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('reducepatch'); h();
    fprintf('@@518:reducepatch\tNOERROR\t\n');
catch err
    fprintf('@@518:reducepatch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('reducevolume'); h();
    fprintf('@@519:reducevolume\tNOERROR\t\n');
catch err
    fprintf('@@519:reducevolume\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('refresh'); h();
    fprintf('@@520:refresh\tNOERROR\t\n');
catch err
    fprintf('@@520:refresh\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('refreshdata'); h();
    fprintf('@@521:refreshdata\tNOERROR\t\n');
catch err
    fprintf('@@521:refreshdata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('regionpicker'); h();
    fprintf('@@522:regionpicker\tNOERROR\t\n');
catch err
    fprintf('@@522:regionpicker\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('regionZoomInteraction'); h();
    fprintf('@@523:regionZoomInteraction\tNOERROR\t\n');
catch err
    fprintf('@@523:regionZoomInteraction\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('removeToolbarExplorationButtons'); h();
    fprintf('@@524:removeToolbarExplorationButtons\tNOERROR\t\n');
catch err
    fprintf('@@524:removeToolbarExplorationButtons\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rendererinfo'); h();
    fprintf('@@525:rendererinfo\tNOERROR\t\n');
catch err
    fprintf('@@525:rendererinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('reset'); h();
    fprintf('@@526:reset\tNOERROR\t\n');
catch err
    fprintf('@@526:reset\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('resetplotview'); h();
    fprintf('@@527:resetplotview\tNOERROR\t\n');
catch err
    fprintf('@@527:resetplotview\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rgb2hex'); h();
    fprintf('@@528:rgb2hex\tNOERROR\t\n');
catch err
    fprintf('@@528:rgb2hex\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rgbplot'); h();
    fprintf('@@529:rgbplot\tNOERROR\t\n');
catch err
    fprintf('@@529:rgbplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rlim'); h();
    fprintf('@@530:rlim\tNOERROR\t\n');
catch err
    fprintf('@@530:rlim\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rmappdata'); h();
    fprintf('@@531:rmappdata\tNOERROR\t\n');
catch err
    fprintf('@@531:rmappdata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rose'); h();
    fprintf('@@532:rose\tNOERROR\t\n');
catch err
    fprintf('@@532:rose\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rotate'); h();
    fprintf('@@533:rotate\tNOERROR\t\n');
catch err
    fprintf('@@533:rotate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rotateInteraction'); h();
    fprintf('@@535:rotateInteraction\tNOERROR\t\n');
catch err
    fprintf('@@535:rotateInteraction\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rtickangle'); h();
    fprintf('@@536:rtickangle\tNOERROR\t\n');
catch err
    fprintf('@@536:rtickangle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rtickformat'); h();
    fprintf('@@537:rtickformat\tNOERROR\t\n');
catch err
    fprintf('@@537:rtickformat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rticklabels'); h();
    fprintf('@@538:rticklabels\tNOERROR\t\n');
catch err
    fprintf('@@538:rticklabels\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rticks'); h();
    fprintf('@@539:rticks\tNOERROR\t\n');
catch err
    fprintf('@@539:rticks\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ruler2num'); h();
    fprintf('@@540:ruler2num\tNOERROR\t\n');
catch err
    fprintf('@@540:ruler2num\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rulerPanInteraction'); h();
    fprintf('@@541:rulerPanInteraction\tNOERROR\t\n');
catch err
    fprintf('@@541:rulerPanInteraction\tCAUGHT\t%s\n', err.message);
end
