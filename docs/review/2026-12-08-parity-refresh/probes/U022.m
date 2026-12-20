% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('tsnanvar'); h();
    fprintf('@@864:tsnanvar\tNOERROR\t\n');
catch err
    fprintf('@@864:tsnanvar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsnewevent'); h();
    fprintf('@@865:tsnewevent\tNOERROR\t\n');
catch err
    fprintf('@@865:tsnewevent\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tspnmatch'); h();
    fprintf('@@866:tspnmatch\tNOERROR\t\n');
catch err
    fprintf('@@866:tspnmatch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsprctile'); h();
    fprintf('@@867:tsprctile\tNOERROR\t\n');
catch err
    fprintf('@@867:tsprctile\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tspvformat'); h();
    fprintf('@@868:tspvformat\tNOERROR\t\n');
catch err
    fprintf('@@868:tspvformat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tssorttime'); h();
    fprintf('@@869:tssorttime\tNOERROR\t\n');
catch err
    fprintf('@@869:tssorttime\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tsunitconv'); h();
    fprintf('@@870:tsunitconv\tNOERROR\t\n');
catch err
    fprintf('@@870:tsunitconv\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('utTrimNans'); h();
    fprintf('@@871:utTrimNans\tNOERROR\t\n');
catch err
    fprintf('@@871:utTrimNans\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uttsget'); h();
    fprintf('@@872:uttsget\tNOERROR\t\n');
catch err
    fprintf('@@872:uttsget\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mltbxfinfo'); h();
    fprintf('@@873:mltbxfinfo\tNOERROR\t\n');
catch err
    fprintf('@@873:mltbxfinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uibutton'); h();
    fprintf('@@874:uibutton\tNOERROR\t\n');
catch err
    fprintf('@@874:uibutton\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uicheckbox'); h();
    fprintf('@@875:uicheckbox\tNOERROR\t\n');
catch err
    fprintf('@@875:uicheckbox\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uicolorpicker'); h();
    fprintf('@@876:uicolorpicker\tNOERROR\t\n');
catch err
    fprintf('@@876:uicolorpicker\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uidatepicker'); h();
    fprintf('@@877:uidatepicker\tNOERROR\t\n');
catch err
    fprintf('@@877:uidatepicker\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uidropdown'); h();
    fprintf('@@878:uidropdown\tNOERROR\t\n');
catch err
    fprintf('@@878:uidropdown\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uieditfield'); h();
    fprintf('@@879:uieditfield\tNOERROR\t\n');
catch err
    fprintf('@@879:uieditfield\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uigauge'); h();
    fprintf('@@880:uigauge\tNOERROR\t\n');
catch err
    fprintf('@@880:uigauge\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uigridlayout'); h();
    fprintf('@@881:uigridlayout\tNOERROR\t\n');
catch err
    fprintf('@@881:uigridlayout\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiheading'); h();
    fprintf('@@882:uiheading\tNOERROR\t\n');
catch err
    fprintf('@@882:uiheading\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uihtml'); h();
    fprintf('@@883:uihtml\tNOERROR\t\n');
catch err
    fprintf('@@883:uihtml\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uihyperlink'); h();
    fprintf('@@884:uihyperlink\tNOERROR\t\n');
catch err
    fprintf('@@884:uihyperlink\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiimage'); h();
    fprintf('@@885:uiimage\tNOERROR\t\n');
catch err
    fprintf('@@885:uiimage\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiknob'); h();
    fprintf('@@886:uiknob\tNOERROR\t\n');
catch err
    fprintf('@@886:uiknob\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uilabel'); h();
    fprintf('@@887:uilabel\tNOERROR\t\n');
catch err
    fprintf('@@887:uilabel\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uilamp'); h();
    fprintf('@@888:uilamp\tNOERROR\t\n');
catch err
    fprintf('@@888:uilamp\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uilistbox'); h();
    fprintf('@@889:uilistbox\tNOERROR\t\n');
catch err
    fprintf('@@889:uilistbox\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiradiobutton'); h();
    fprintf('@@890:uiradiobutton\tNOERROR\t\n');
catch err
    fprintf('@@890:uiradiobutton\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uislider'); h();
    fprintf('@@891:uislider\tNOERROR\t\n');
catch err
    fprintf('@@891:uislider\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uispinner'); h();
    fprintf('@@892:uispinner\tNOERROR\t\n');
catch err
    fprintf('@@892:uispinner\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uistyle'); h();
    fprintf('@@893:uistyle\tNOERROR\t\n');
catch err
    fprintf('@@893:uistyle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uiswitch'); h();
    fprintf('@@894:uiswitch\tNOERROR\t\n');
catch err
    fprintf('@@894:uiswitch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitextarea'); h();
    fprintf('@@895:uitextarea\tNOERROR\t\n');
catch err
    fprintf('@@895:uitextarea\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitogglebutton'); h();
    fprintf('@@896:uitogglebutton\tNOERROR\t\n');
catch err
    fprintf('@@896:uitogglebutton\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitree'); h();
    fprintf('@@897:uitree\tNOERROR\t\n');
catch err
    fprintf('@@897:uitree\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitreenode'); h();
    fprintf('@@898:uitreenode\tNOERROR\t\n');
catch err
    fprintf('@@898:uitreenode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('uitimescope'); h();
    fprintf('@@899:uitimescope\tNOERROR\t\n');
catch err
    fprintf('@@899:uitimescope\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('activateuimode'); h();
    fprintf('@@900:activateuimode\tNOERROR\t\n');
catch err
    fprintf('@@900:activateuimode\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('align'); h();
    fprintf('@@901:align\tNOERROR\t\n');
catch err
    fprintf('@@901:align\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('allchild'); h();
    fprintf('@@902:allchild\tNOERROR\t\n');
catch err
    fprintf('@@902:allchild\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('awtcreate'); h();
    fprintf('@@903:awtcreate\tNOERROR\t\n');
catch err
    fprintf('@@903:awtcreate\tCAUGHT\t%s\n', err.message);
end
