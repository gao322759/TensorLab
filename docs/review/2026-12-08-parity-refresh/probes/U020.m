% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('memory'); h();
    fprintf('@@784:memory\tNOERROR\t\n');
catch err
    fprintf('@@784:memory\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('canUseGPU'); h();
    fprintf('@@785:canUseGPU\tNOERROR\t\n');
catch err
    fprintf('@@785:canUseGPU\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('canUseParallelPool'); h();
    fprintf('@@786:canUseParallelPool\tNOERROR\t\n');
catch err
    fprintf('@@786:canUseParallelPool\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('parfeval'); h();
    fprintf('@@787:parfeval\tNOERROR\t\n');
catch err
    fprintf('@@787:parfeval\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('parfevalOnAll'); h();
    fprintf('@@788:parfevalOnAll\tNOERROR\t\n');
catch err
    fprintf('@@788:parfevalOnAll\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('parforOptions'); h();
    fprintf('@@789:parforOptions\tNOERROR\t\n');
catch err
    fprintf('@@789:parforOptions\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ticBytes'); h();
    fprintf('@@790:ticBytes\tNOERROR\t\n');
catch err
    fprintf('@@790:ticBytes\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tocBytes'); h();
    fprintf('@@791:tocBytes\tNOERROR\t\n');
catch err
    fprintf('@@791:tocBytes\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('pathtool'); h();
    fprintf('@@792:pathtool\tNOERROR\t\n');
catch err
    fprintf('@@792:pathtool\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('automesh'); h();
    fprintf('@@793:automesh\tNOERROR\t\n');
catch err
    fprintf('@@793:automesh\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('boundary'); h();
    fprintf('@@794:boundary\tNOERROR\t\n');
catch err
    fprintf('@@794:boundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('boundaryshape'); h();
    fprintf('@@795:boundaryshape\tNOERROR\t\n');
catch err
    fprintf('@@795:boundaryshape\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('nsidedpoly'); h();
    fprintf('@@796:nsidedpoly\tNOERROR\t\n');
catch err
    fprintf('@@796:nsidedpoly\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('polybuffer'); h();
    fprintf('@@797:polybuffer\tNOERROR\t\n');
catch err
    fprintf('@@797:polybuffer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('polyshape'); h();
    fprintf('@@798:polyshape\tNOERROR\t\n');
catch err
    fprintf('@@798:polyshape\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('qhull'); h();
    fprintf('@@799:qhull\tNOERROR\t\n');
catch err
    fprintf('@@799:qhull\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('splncore'); h();
    fprintf('@@800:splncore\tNOERROR\t\n');
catch err
    fprintf('@@800:splncore\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('stlread'); h();
    fprintf('@@801:stlread\tNOERROR\t\n');
catch err
    fprintf('@@801:stlread\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('stlwrite'); h();
    fprintf('@@802:stlwrite\tNOERROR\t\n');
catch err
    fprintf('@@802:stlwrite\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('voronoin'); h();
    fprintf('@@803:voronoin\tNOERROR\t\n');
catch err
    fprintf('@@803:voronoin\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('xychk'); h();
    fprintf('@@804:xychk\tNOERROR\t\n');
catch err
    fprintf('@@804:xychk\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('xyzchk'); h();
    fprintf('@@805:xyzchk\tNOERROR\t\n');
catch err
    fprintf('@@805:xyzchk\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('xyzvchk'); h();
    fprintf('@@806:xyzvchk\tNOERROR\t\n');
catch err
    fprintf('@@806:xyzvchk\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('currentProject'); h();
    fprintf('@@807:currentProject\tNOERROR\t\n');
catch err
    fprintf('@@807:currentProject\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('newCustomTask'); h();
    fprintf('@@808:newCustomTask\tNOERROR\t\n');
catch err
    fprintf('@@808:newCustomTask\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('openProject'); h();
    fprintf('@@809:openProject\tNOERROR\t\n');
catch err
    fprintf('@@809:openProject\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('RandStream'); h();
    fprintf('@@810:RandStream\tNOERROR\t\n');
catch err
    fprintf('@@810:RandStream\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('instrcb'); h();
    fprintf('@@811:instrcb\tNOERROR\t\n');
catch err
    fprintf('@@811:instrcb\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('instrfind'); h();
    fprintf('@@812:instrfind\tNOERROR\t\n');
catch err
    fprintf('@@812:instrfind\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('instrfindall'); h();
    fprintf('@@813:instrfindall\tNOERROR\t\n');
catch err
    fprintf('@@813:instrfindall\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('serial'); h();
    fprintf('@@814:serial\tNOERROR\t\n');
catch err
    fprintf('@@814:serial\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('seriallist'); h();
    fprintf('@@815:seriallist\tNOERROR\t\n');
catch err
    fprintf('@@815:seriallist\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('serialExplorer'); h();
    fprintf('@@816:serialExplorer\tNOERROR\t\n');
catch err
    fprintf('@@816:serialExplorer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('serialport'); h();
    fprintf('@@817:serialport\tNOERROR\t\n');
catch err
    fprintf('@@817:serialport\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('serialportfind'); h();
    fprintf('@@818:serialportfind\tNOERROR\t\n');
catch err
    fprintf('@@818:serialportfind\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('serialportlist'); h();
    fprintf('@@819:serialportlist\tNOERROR\t\n');
catch err
    fprintf('@@819:serialportlist\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('matlabdrive'); h();
    fprintf('@@820:matlabdrive\tNOERROR\t\n');
catch err
    fprintf('@@820:matlabdrive\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('alphanumericBoundary'); h();
    fprintf('@@821:alphanumericBoundary\tNOERROR\t\n');
catch err
    fprintf('@@821:alphanumericBoundary\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('alphanumericsPattern'); h();
    fprintf('@@822:alphanumericsPattern\tNOERROR\t\n');
catch err
    fprintf('@@822:alphanumericsPattern\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('asFewOfPattern'); h();
    fprintf('@@823:asFewOfPattern\tNOERROR\t\n');
catch err
    fprintf('@@823:asFewOfPattern\tCAUGHT\t%s\n', err.message);
end
