% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('mapreduce'); h();
    fprintf('@@744:mapreduce\tNOERROR\t\n');
catch err
    fprintf('@@744:mapreduce\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mapreducer'); h();
    fprintf('@@745:mapreducer\tNOERROR\t\n');
catch err
    fprintf('@@745:mapreducer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('imformats'); h();
    fprintf('@@746:imformats\tNOERROR\t\n');
catch err
    fprintf('@@746:imformats\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('Tiff'); h();
    fprintf('@@747:Tiff\tNOERROR\t\n');
catch err
    fprintf('@@747:Tiff\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cdfepoch'); h();
    fprintf('@@748:cdfepoch\tNOERROR\t\n');
catch err
    fprintf('@@748:cdfepoch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cdfinfo'); h();
    fprintf('@@749:cdfinfo\tNOERROR\t\n');
catch err
    fprintf('@@749:cdfinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cdfread'); h();
    fprintf('@@750:cdfread\tNOERROR\t\n');
catch err
    fprintf('@@750:cdfread\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cdfwrite'); h();
    fprintf('@@751:cdfwrite\tNOERROR\t\n');
catch err
    fprintf('@@751:cdfwrite\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdf'); h();
    fprintf('@@752:hdf\tNOERROR\t\n');
catch err
    fprintf('@@752:hdf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdf5'); h();
    fprintf('@@753:hdf5\tNOERROR\t\n');
catch err
    fprintf('@@753:hdf5\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfan'); h();
    fprintf('@@754:hdfan\tNOERROR\t\n');
catch err
    fprintf('@@754:hdfan\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfdf24'); h();
    fprintf('@@755:hdfdf24\tNOERROR\t\n');
catch err
    fprintf('@@755:hdfdf24\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfdfr8'); h();
    fprintf('@@756:hdfdfr8\tNOERROR\t\n');
catch err
    fprintf('@@756:hdfdfr8\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfh'); h();
    fprintf('@@757:hdfh\tNOERROR\t\n');
catch err
    fprintf('@@757:hdfh\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfhd'); h();
    fprintf('@@758:hdfhd\tNOERROR\t\n');
catch err
    fprintf('@@758:hdfhd\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfhe'); h();
    fprintf('@@759:hdfhe\tNOERROR\t\n');
catch err
    fprintf('@@759:hdfhe\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfhx'); h();
    fprintf('@@760:hdfhx\tNOERROR\t\n');
catch err
    fprintf('@@760:hdfhx\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfinfo'); h();
    fprintf('@@761:hdfinfo\tNOERROR\t\n');
catch err
    fprintf('@@761:hdfinfo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfml'); h();
    fprintf('@@762:hdfml\tNOERROR\t\n');
catch err
    fprintf('@@762:hdfml\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfpt'); h();
    fprintf('@@763:hdfpt\tNOERROR\t\n');
catch err
    fprintf('@@763:hdfpt\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfread'); h();
    fprintf('@@764:hdfread\tNOERROR\t\n');
catch err
    fprintf('@@764:hdfread\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfv'); h();
    fprintf('@@765:hdfv\tNOERROR\t\n');
catch err
    fprintf('@@765:hdfv\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfvf'); h();
    fprintf('@@766:hdfvf\tNOERROR\t\n');
catch err
    fprintf('@@766:hdfvf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfvh'); h();
    fprintf('@@767:hdfvh\tNOERROR\t\n');
catch err
    fprintf('@@767:hdfvh\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hdfvs'); h();
    fprintf('@@768:hdfvs\tNOERROR\t\n');
catch err
    fprintf('@@768:hdfvs\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpmAddRepository'); h();
    fprintf('@@769:mpmAddRepository\tNOERROR\t\n');
catch err
    fprintf('@@769:mpmAddRepository\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpmcreate'); h();
    fprintf('@@770:mpmcreate\tNOERROR\t\n');
catch err
    fprintf('@@770:mpmcreate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpminstall'); h();
    fprintf('@@771:mpminstall\tNOERROR\t\n');
catch err
    fprintf('@@771:mpminstall\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpmlist'); h();
    fprintf('@@772:mpmlist\tNOERROR\t\n');
catch err
    fprintf('@@772:mpmlist\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpmListRepositories'); h();
    fprintf('@@773:mpmListRepositories\tNOERROR\t\n');
catch err
    fprintf('@@773:mpmListRepositories\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpmRemoveRepository'); h();
    fprintf('@@774:mpmRemoveRepository\tNOERROR\t\n');
catch err
    fprintf('@@774:mpmRemoveRepository\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpmsearch'); h();
    fprintf('@@775:mpmsearch\tNOERROR\t\n');
catch err
    fprintf('@@775:mpmsearch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpmuninstall'); h();
    fprintf('@@776:mpmuninstall\tNOERROR\t\n');
catch err
    fprintf('@@776:mpmuninstall\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('echotcpip'); h();
    fprintf('@@777:echotcpip\tNOERROR\t\n');
catch err
    fprintf('@@777:echotcpip\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tcpclientfind'); h();
    fprintf('@@778:tcpclientfind\tNOERROR\t\n');
catch err
    fprintf('@@778:tcpclientfind\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('tcpipExplorer'); h();
    fprintf('@@779:tcpipExplorer\tNOERROR\t\n');
catch err
    fprintf('@@779:tcpipExplorer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('optimplotfunccount'); h();
    fprintf('@@780:optimplotfunccount\tNOERROR\t\n');
catch err
    fprintf('@@780:optimplotfunccount\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('optimplotfval'); h();
    fprintf('@@781:optimplotfval\tNOERROR\t\n');
catch err
    fprintf('@@781:optimplotfval\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('optimplotx'); h();
    fprintf('@@782:optimplotx\tNOERROR\t\n');
catch err
    fprintf('@@782:optimplotx\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('loadenv'); h();
    fprintf('@@783:loadenv\tNOERROR\t\n');
catch err
    fprintf('@@783:loadenv\tCAUGHT\t%s\n', err.message);
end
