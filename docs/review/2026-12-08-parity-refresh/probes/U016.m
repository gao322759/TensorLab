% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('ztickangle'); h();
    fprintf('@@623:ztickangle\tNOERROR\t\n');
catch err
    fprintf('@@623:ztickangle\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ztickformat'); h();
    fprintf('@@624:ztickformat\tNOERROR\t\n');
catch err
    fprintf('@@624:ztickformat\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('zticklabels'); h();
    fprintf('@@625:zticklabels\tNOERROR\t\n');
catch err
    fprintf('@@625:zticklabels\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('zticks'); h();
    fprintf('@@626:zticks\tNOERROR\t\n');
catch err
    fprintf('@@626:zticks\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('actxproxy'); h();
    fprintf('@@627:actxproxy\tNOERROR\t\n');
catch err
    fprintf('@@627:actxproxy\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gui_mainfcn'); h();
    fprintf('@@628:gui_mainfcn\tNOERROR\t\n');
catch err
    fprintf('@@628:gui_mainfcn\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('guide'); h();
    fprintf('@@629:guide\tNOERROR\t\n');
catch err
    fprintf('@@629:guide\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('guidefunc'); h();
    fprintf('@@630:guidefunc\tNOERROR\t\n');
catch err
    fprintf('@@630:guidefunc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('guidemfile'); h();
    fprintf('@@631:guidemfile\tNOERROR\t\n');
catch err
    fprintf('@@631:guidemfile\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('guideopts'); h();
    fprintf('@@632:guideopts\tNOERROR\t\n');
catch err
    fprintf('@@632:guideopts\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('adis16505'); h();
    fprintf('@@633:adis16505\tNOERROR\t\n');
catch err
    fprintf('@@633:adis16505\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('adxl345'); h();
    fprintf('@@634:adxl345\tNOERROR\t\n');
catch err
    fprintf('@@634:adxl345\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('arduinoExplorer'); h();
    fprintf('@@635:arduinoExplorer\tNOERROR\t\n');
catch err
    fprintf('@@635:arduinoExplorer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bmi160'); h();
    fprintf('@@636:bmi160\tNOERROR\t\n');
catch err
    fprintf('@@636:bmi160\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bmp280'); h();
    fprintf('@@637:bmp280\tNOERROR\t\n');
catch err
    fprintf('@@637:bmp280\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bno055'); h();
    fprintf('@@638:bno055\tNOERROR\t\n');
catch err
    fprintf('@@638:bno055\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('hts221'); h();
    fprintf('@@639:hts221\tNOERROR\t\n');
catch err
    fprintf('@@639:hts221\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('icm20948'); h();
    fprintf('@@640:icm20948\tNOERROR\t\n');
catch err
    fprintf('@@640:icm20948\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lis3dh'); h();
    fprintf('@@641:lis3dh\tNOERROR\t\n');
catch err
    fprintf('@@641:lis3dh\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lps22hb'); h();
    fprintf('@@642:lps22hb\tNOERROR\t\n');
catch err
    fprintf('@@642:lps22hb\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm303c'); h();
    fprintf('@@643:lsm303c\tNOERROR\t\n');
catch err
    fprintf('@@643:lsm303c\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm6ds3'); h();
    fprintf('@@644:lsm6ds3\tNOERROR\t\n');
catch err
    fprintf('@@644:lsm6ds3\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm6ds3h'); h();
    fprintf('@@645:lsm6ds3h\tNOERROR\t\n');
catch err
    fprintf('@@645:lsm6ds3h\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm6dsl'); h();
    fprintf('@@646:lsm6dsl\tNOERROR\t\n');
catch err
    fprintf('@@646:lsm6dsl\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm6dsm'); h();
    fprintf('@@647:lsm6dsm\tNOERROR\t\n');
catch err
    fprintf('@@647:lsm6dsm\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm6dso'); h();
    fprintf('@@648:lsm6dso\tNOERROR\t\n');
catch err
    fprintf('@@648:lsm6dso\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm6dsr'); h();
    fprintf('@@649:lsm6dsr\tNOERROR\t\n');
catch err
    fprintf('@@649:lsm6dsr\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('lsm9ds1'); h();
    fprintf('@@650:lsm9ds1\tNOERROR\t\n');
catch err
    fprintf('@@650:lsm9ds1\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mag3110'); h();
    fprintf('@@651:mag3110\tNOERROR\t\n');
catch err
    fprintf('@@651:mag3110\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mma8652'); h();
    fprintf('@@652:mma8652\tNOERROR\t\n');
catch err
    fprintf('@@652:mma8652\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mobiledev'); h();
    fprintf('@@653:mobiledev\tNOERROR\t\n');
catch err
    fprintf('@@653:mobiledev\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mobiledevlist'); h();
    fprintf('@@654:mobiledevlist\tNOERROR\t\n');
catch err
    fprintf('@@654:mobiledevlist\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpu6050'); h();
    fprintf('@@655:mpu6050\tNOERROR\t\n');
catch err
    fprintf('@@655:mpu6050\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mpu9250'); h();
    fprintf('@@656:mpu9250\tNOERROR\t\n');
catch err
    fprintf('@@656:mpu9250\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('raspberryPiResourceMonitor'); h();
    fprintf('@@657:raspberryPiResourceMonitor\tNOERROR\t\n');
catch err
    fprintf('@@657:raspberryPiResourceMonitor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('readMobileSensorData'); h();
    fprintf('@@658:readMobileSensorData\tNOERROR\t\n');
catch err
    fprintf('@@658:readMobileSensorData\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('builddocsearchdb'); h();
    fprintf('@@659:builddocsearchdb\tNOERROR\t\n');
catch err
    fprintf('@@659:builddocsearchdb\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('demo'); h();
    fprintf('@@660:demo\tNOERROR\t\n');
catch err
    fprintf('@@660:demo\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('doc'); h();
    fprintf('@@661:doc\tNOERROR\t\n');
catch err
    fprintf('@@661:doc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('docsearch'); h();
    fprintf('@@662:docsearch\tNOERROR\t\n');
catch err
    fprintf('@@662:docsearch\tCAUGHT\t%s\n', err.message);
end
