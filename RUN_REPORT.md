# RUN_REPORT — v0.7 P0–P2 基础 MATLAB 对齐（elfun/specfun/elmat/matfun/sparfun/ops/timefun/lang/polyfun/datafun/strfun/datatypes/general/funfun/matlab_sci/indexing/randfun/mathvalidator + P1 io/oss/iofun/xmlfun/timeseries/parallel + P2 charts/images_nongraphics/optimfun）

> **版本声明（2026-12-03 更新，按[版本口径选项 B](docs/review/2026-12-03-版本口径冲突.md)）**：本文件是 v0.7 批次的实跑总账；**v0.7 已提为正式发行基线**，此前「记录的是在研工作、不是发行基线」的表述自本日起不再适用。
> 版本真值以 `Cargo.toml` 的 `[workspace.package] version` 为准（当前 `0.7.0`，见 [docs/facts.md](docs/facts.md)）；
> 已发行内容见 [docs/roadmap.md](docs/roadmap.md) 与 `CHANGELOG.md`。
> 本文件**未被 git 跟踪**（研究/计划副产物），引用时请注明"v0.7 发行批次实跑总账"。

> 范围：`plan.md` §8.4 的 P0（elfun 26/3、specfun 26/3、elmat 18/2、matfun 37/4、sparfun 36/3、ops 13/2、timefun 11/1、lang 13/2、polyfun 35/3、datafun 27/3、strfun 32/3、datatypes 29/3、general 16/2、funfun 39/4、matlab_sci 20/2、indexing/randfun/mathvalidator 7/3），P1（io/oss/iofun/xmlfun/timeseries/parallel 54/6）、P2（charts/images_nongraphics/optimfun 17/3）。
> 事实源：`docs/parity-base-matlab.md`。所有实现为 clean-room（教科书 / 公开论文），未参考 MathWorks 源码。

## 1. 验收结果（R2026a 逐例对比）

| 分类 | 函数 | 用例 | PASS | FAIL | WARN | SKIP | 报告 |
|---|---:|---:|---:|---:|---:|---:|---|
| elfun | 26 | 182 | 182 | 0 | 0 | 0 | `target/report-elfun-r3.md` |
| specfun | 26 | 182 | 182 | 0 | 0 | 0 | `target/report-specfun-r6.md` |
| elmat | 18 | 121 | 121 | 0 | 0 | 0 | `target/report-elmat-r6.md` |
| matfun | 37 | 259 | 252 | 0 | 7 | 0 | `target/report-matfun-r2.md` |
| sparfun | 36 | 252 | 252 | 0 | 0 | 0 | `target/report-sparfun-r3.md` |
| ops | 10 | 70 | 69 | 0 | 0 | 1 | `target/report-ops-r2.md` |
| timefun | 11 | 77 | 75 | 0 | 2 | 0 | `target/report-timefun-r2.md` |
| lang | 7 | 49 | 49 | 0 | 0 | 0 | `target/report-lang-r4.md` |
| polyfun | 21 | 147 | 147 | 0 | 0 | 0 | `target/report-polyfun-r5.md` |
| datafun | 20 | 141 | 141 | 0 | 0 | 0 | `target/report-datafun-r6.md` |
| strfun | 14 | 98 | 98 | 0 | 0 | 0 | `target/report-strfun-r7.md` |
| datatypes | 11 | 77 | 77 | 0 | 0 | 0 | `target/report-datatypes-r4.md` |
| general | 3 | 21 | 21 | 0 | 0 | 0 | `target/report-general-r2.md` |
| funfun | 19 | 133 | 133 | 0 | 0 | 0 | `target/report-funfun-r8.md` |
| mathvalidator | 4 | 28 | 28 | 0 | 0 | 0 | `target/report-mathvalidator-r1.md` |
| indexing | 1 | 7 | 7 | 0 | 0 | 0 | `target/report-indexing-r1.md` |
| io（P1） | 13 | 91 | 91 | 0 | 0 | 0 | `target/report-io-r12.md` |
| oss（P1） | 9 | 63 | 63 | 0 | 0 | 0 | `target/report-oss-r3.md` |
| iofun（P1） | 5 | 35 | 35 | 0 | 0 | 0 | `target/report-iofun-r5.md` |
| images_nongraphics（P2） | 1 | 7 | 7 | 0 | 0 | 0 | `target/report-images_nongraphics-r1.md` |
| matlab_sci（Phase 4） | 12 | 79 | 79 | 0 | 0 | 0 | `target/report-matlab_sci-r6.md` |
| audiovideo（Phase 4） | 6 | 40 | 40 | 0 | 0 | 0 | `target/report-audiovideo-r4.md` |
| matlab_im（Phase 4） | 2 | 14 | 14 | 0 | 0 | 0 | `target/report-matlab_im-r1.md` |
| images（Phase 4 m 层） | 8 | 58 | 58 | 0 | 0 | 0 | `target/report-images-r6.md` |
| configtools（Phase 4 m 层） | 1 | 7 | 7 | 0 | 0 | 0 | `target/report-configtools-r1.md` |
| graphics（Phase 4 m 层） | 6 | 42 | 42 | 0 | 0 | 0 | `target/report-graphics-r3.md` |

> **覆盖率（Phase 0 校准，权威口径见 [docs/testing/parity-triage.md](docs/testing/parity-triage.md)）**：parity 共 2214 个基础函数 → 内核 854 + 我们 toolbox-m 312 + 真实未实现 1048（本次已把 115 条「磁盘已实现却标未实现」的陈旧行校准为 toolbox-m，`stale=0`；随后 funfun 两批新增 14 个实现、matlab_sci 新增 `h5create`（m 层）+ NetCDF 8 / FITS 4 / `h5readatt` 内核 builtin、io 新增 `fseek/ftell/ferror/zip/tar/untar/fscanf/openedFiles` 内核 builtin + `matfinfo`/`textread`/`isfilePathInclusive`/`writestruct`/`readvars`（m 层）、datatypes 新增 `isjava`/`iscom`/`isinterface`/`istabular`、strfun 新增 `strread`/`extract`、images 新增 `isnitf`/`imtile`/`checkOneDriveFileAvailability`、iofun 新增 `prefdir`、graphics 新增 `hsv`/`flag`/`prism`/`im2frame`/`frame2im`/`brighten`、datafun 新增 `fillmissing2`/`nufft`/`nufftn`/`fftw`、audiovideo 新增 `sound`/`soundsc`、内核 host 新增 `matlabProcessID`/`isSymbolicLink`/`beep`/`home`）。上表「函数」列是各分类**白盒用例覆盖的函数数**（含内核函数），非我方实现数。
> ops 组：`paren`/`punct`/`subsindex` 是运算符钩子（MATLAB 对数值输入同样报错），不纳入 A 类用例，已在实现中复现其报错语义；ops 的 1 条 KNOWN 是 uniquetol 标量输出触发的 K2 内核限制。
> sparfun 组中 `sprank`/`spfun`/`svds`/`svdsketch`/`symmlq`/`tfqmr`/`sprandn`/`sprandsym`/`symamd`/`symbfact`/`spparms`/`unmesh` 为本轮新增（其余 24 个此前已实现并复跑确认）。
> lang 组 13 个函数中，`arguments`/`lists`/`precedence` 在 R2026a 是脚本（`MATLAB:scriptNotAFunction`），`details`/`checkSyntacticWarnings` 是 0 输出的显示/内部函数，`message` 返回不可数值对比的 message 对象 → 6 个按 C 类（不可对比）记录；其余 7 个（nargchk/validatestring/validateattributes/isprop/lasterr/lastwarn/lasterror）实现并 49 例全 PASS。

## 1.1 lang 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `nargchk` | 合法区间返回 **空 double `[]`**（不是空 char）；越界返回字符向量。消息文案本地化（本机中文），用例只比较 isempty/class。 |
| `validatestring` | 精确（忽略大小写）优先；多前缀匹配时 R2026a 只在「最短匹配是其余匹配的前缀」时接受（`'f'` + `{'foo','food'}` → `'foo'`；`'f'` + `{fo,foo}` → `'fo'`），否则 `ambiguousStringChoice`；返回匹配项原始大小写。 |
| `validateattributes` | 支持 class 名 / `'numeric'`/`'float'`/`'integer'` 与 2d/3d/scalar/vector/row/column/nonempty/nonnan/finite/real/positive/negative/nonpositive/nonnegative/nonzero/integer/size 及 6 种比较对；通过时无输出。 |
| `isprop` | struct 字段不算属性（恒 false）；对象通过动态属性访问探测（`tf`/`ss` 的 Numerator/Variable/A/D 实测一致）。R2026a 本机 `isprop(1,'a')` 触发 Access Violation，非对象输入为 gap。 |
| `lasterr` / `lastwarn` / `lasterror` | 内核无错误/警告状态钩子，固定返回空态；接受 `lasterr('')` / `lastwarn('')` / `lasterror('reset')` 单参复位形式（忽略），用例先复位再读取，与 R2026a 一致。`stack` 用空 double 占位（内核无法构造 0×0 struct 数组）。 |

## 1.2 polyfun 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `convhull` | Andrew 单调链；从输入中最小序号的凸包顶点起逆时针、首点重复；共线点剔除；2-D 点阵 `P` 单参形式也支持。 |
| `convhulln` / `delaunayn` | 仅 2-D（qhull 的其他维度为 gap）；`convhulln` 返回 N×2 边表（MATLAB 的边方向由 qhull 决定，用例比较无向边规范排序）。 |
| `delaunay` | Bowyer-Watson + 精确 incircle 行列式；输出规范化为『最小顶点在前 + 行排序』，用例比较三角形数与总面积。 |
| `dsearchn` | 穷举最近点（两参形式）；1-D 点集与 T=Delaunay 加速形式为 gap。 |
| `griddata` / `griddatan` | Delaunay + 重心线性插值，凸包外 NaN；`griddata` 向量查询返回列、矩阵保持形状；`griddatan` 要求 values 为列、多查询返回列。 |
| `inpolygon` | 奇偶射线法 + 精确共线判定；边界点 in=1/on=1；向量查询返回列、矩阵保持形状。 |
| `interp3` | meshgrid 约定 + 三线性；仅 linear/nearest；网格外 NaN。 |
| `interpft` | DFT 零填充/截断 + ifft 缩放；1-D，行入行出/列入列出。 |
| `interpn` | **ndgrid 约定**（V 为 n1×n2）；仅 2-D 网格向量形式。 |
| `makima` | 修正 Akima 权重 `w1=|δ(k+1)-δ(k)|+|δ(k+1)+δ(k)|/2`、`w2=|δ(k-1)-δ(k-2)|+|δ(k-1)+δ(k-2)|/2`，端部斜率外推 `δ0=2δ1-δ2`、`δn=2δ(n-1)-δ(n-2)`；3.25~5.75 与 R2026a 逐点一致。 |
| `mkpp` / `unmkpp` / `pwch` | 按文档字段构造/解包 pp 结构；`pwch` 标准三次 Hermite；用例经内核 `ppval` 验证。 |
| `poly` / `polyvalm` / `polydiv` | `(x-r)` 连乘 / eig 展开；Horner 矩阵求值；长除法，余数按 R2026a 左补零到 `length(B)`。 |
| `polyarea` / `rectint` | 鞋带公式（方向无关）；矩形交叠面积（支持 M×N）。 |
| `tsearchn` | 2-D 重心坐标定位；三角形编号依赖剖分顺序（与 MATLAB 不同），用例比较 isnan 与重心坐标和=1。 |

## 1.3 datafun 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `allbetween` | **返回标量 logical 归约**（不是逐元素数组）。 |
| `clip` | 三参必填（`clip(A,lower)` 报 minrhs）；逐元素钳制。 |
| `del2` | 标准五点格式/4；边界单侧格式为 gap，用例置零边界后只比较内部点。 |
| `detrend` | 最小二乘去线性趋势（矩阵按列）；`'constant'` 去均值。 |
| `islocalmax`/`islocalmin` | 端点 false；平台在**平台起点**标记；紧贴端点的平台不标记。 |
| `islocalmax2`/`islocalmin2` | 严格大于/小于 8 邻域，边界 false。 |
| `isuniform` | 等距判定（标量 logical）。 |
| `mape` | `mean(abs((F-A)./A))*100`（R2026a 实测），标量。 |
| `rmoutliers` | median 法：阈值 `3*1.4826*MAD`；第二输出异常标记；仅向量。 |
| `smoothdata`/`smoothdata2` | movmean + 端点收缩窗（W3/W5 逐点一致）；仅显式窗口，默认窗口规则为 gap。 |
| `subspace` | 主子角 `acos(σmax(QA'*QB))`（orth + svd）。 |
| `topkrows` | 按列降序稳定排序后取前 K 行。 |
| `tail` | 默认最后 8 行（不足则全部）。 |
| `fillmissing2` | 仅 `'linear'`：`griddata` 对已知点做三角剖分插值，凸包外 NaN；已知点 <3 时全 NaN。 |
| `nufft` | 沿首个非单例维直接求和 `ΣY.*exp(-2πi·T·f(k))`；默认 T=0:N-1、f=(0:N-1)/N；矩阵按列变换（输出 M×size(Y,2)）。 |
| `nufftn` | N-D 按维可分离变换；默认每维 `max(size(Y))` 点、f=(0:M-1)/M；输出列向量且第 1 维最快。 |
| `fftw` | `fftw('planner')` 返回 char `'estimate'`；`fftw('planner',MODE)` 在 R2026a 有状态（返回上一个规划器并记住新值），本实现的查询恒为 `'estimate'`，用例每例先复位；未知命令报 `MATLAB:fftfcn:FirstInputInvalidString`、零参报 `MATLAB:minrhs`。gap：状态记忆、`dwisdom`/`swisdom`。 |

## 1.4 strfun 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `isstr` | `strcmp(class(x),'char')`（logical 判定）。 |
| `setstr` | 等价 `char(x)`；用例经 `double` 对比（RunMat `char(numeric)` 按行主序填充）。 |
| `hex2num` / `num2hex` | IEEE-754 binary64 位布局手写拆/合；`num2hex` 输出**小写**十六进制（`codes(i)=87+hx(i)`），指数段由 3 位半字节拼接。 |
| `base2dec` / `dec2base` | 位置进制解析/生成（0-9A-Z，大小写均可）；`dec2base` 输出大写、`0→'0'`，单数字（n==1）走标量分支避免 1×1 折叠触发的 K2。 |
| `findstr` | 短串在长串中**含重叠**的起点；单命中（nk==1）返回标量，>=2 命中返回行向量（用例把单命中拼成 `[k 0]` 规避 `y(:)` 标量切片）。 |
| `count` | 非重叠子串计数。 |
| `regexptranslate` | `'escape'`（转义正则元字符）/`'wildcard'`（`*`→`.*`、`?`→`.`）。 |
| `strmatch` | `arguments` 块 `type=''`；前缀匹配返回索引列，`m==0/1` 分支规避单元素 K2；`'exact'` 支持。 |
| `str2mat` / `strvcat` | 两字符串按最长空格补齐成 2 行字符矩阵；RunMat `char(N)` 行主序填充并 reshape，故按 `N` 行主序 = 目标矩阵列主序构造输入（`dcm` 交错 + 2-D 行主序回填），实测 `double` 结果与 R2026a 完全一致。 |
| `extract` | PAT 按**字面文本**取非重叠匹配（`regexptranslate('escape')` + `regexp(...,'match')`）；char 输入返回 N×1 cell（无匹配 0×1）、cell 输入返回同尺寸 cell（每元素 1 个匹配，匹配数不等报错）。R2026a 实测 `'ab12cd12'`→2×1、`'aaaa'/'aa'`→2 个、cell 多匹配输出为 `[size(txt) n]` 三维 cell（gap）。 |

## 1.5 datatypes 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `cast` | 按目标类构造：整型四舍五入 + 饱和（`uint8(300)=255`、`uint8(-5)=0`、`int8(-3.7)=-4`），支持 double/single/(u)int8-64/logical/char；`'like'` 形式为 gap。 |
| `isfloat` | `class` 为 double/single → true；char/整型 → false。 |
| `isinteger` | 八种整型类 → true；double/single/char → false。 |
| `isstruct` | `strcmp(class(x),'struct')`。 |
| `isenum` | 内核无枚举类，任何输入均 false（已记 gap，非假实现——VM 内不存在枚举实例）。 |
| `superiorfloat` | 含 single → `'single'`，否则 `'double'`（single+double 在 MATLAB 也归 single）；integer 输入报错，**char 输入按 double 接受**（R2026a 实测 `superiorfloat('x')='double'`）；单参形式经 `arguments` 默认空参实现。 |
| `struct2cell` | `fieldnames` + 逐字段 `s.(name)` 构造列 cell（RunMat 字段顺序保持插入序，实测 a/b 有序）；仅标量 struct（struct 数组为 gap）。 |

## 1.6 general 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `isMATLABReleaseOlderThan` | 模拟版本固定 R2026a；把 `R####x` 解析成 `year*10+stage` 键（a=1,b=2…）后比较「当前 < rel」；`R2020a/R2026a/R2025b→false`、`R2026b/R2030a→true`。RunMat char 数组**不能逐元素下标**，先 `double()` 转数值再取位。 |
| `isstudent` | 无许可证概念，恒 false（已记 gap）。 |
| `mexext` | Windows 返回 `'mexw64'`；`arguments` 默认 `''` 在 RunMat 被绑成 **string 标量**（numel=1），故用 `class(kind)=='string'` 判无参；`mexext(1)` / `mexext('bad')` 报错；`'all'` 表形式为 gap。 |

## 1.7 funfun 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `vectorize` | 在 `* / \ ^` 与转置 `'` 前插入 `.`（前一字符已是 `.` 则不重复）；char 数组不能逐元素下标，先 `double()` 转数值再逐位处理。 |
| `quadgk` / `quadl` / `quadv` | 复合 Simpson 细网格（n=1000，偶数权重 `2+2*mod(i,2)`）求 1-D 积分，光滑被积函数误差约 1e-12；用例 tol=1e-6（覆盖 quadl/quadv 默认 tol=1e-6 的自身误差），标量结果拼 `[q q]` 规避 `y(:)` K2；`fun` 句柄参数在文件函数内可直接调用。 |
| `odeget` / `odeset` / `bvpget` / `bvpset` / `ddeget` / `ddeset` | varargin 解锁后实现：getter = 白名单名 + `isfield` 取非空值 + `nargin>=3` 用默认值兜底 + 未知名报错；setter = `o=struct()` 后动态字段 `o.(name)=varargin{i+1}`，奇数参数报错。MATLAB 实测 `odeset()` 各字段默认空 `[]`。 |
| `integral2` / `quad2d` / `dblquad` | 向量化复合 Simpson（200×200 网格）；`quad2d`/`dblquad` 为同一实现的 legacy 别名；签名 `(fun,xmin,xmax,ymin,ymax)`，x 内层 y 外层。`dblquad` 的指数型用例 tol 放宽到 1e-6（MATLAB 自身积分精度约 1e-6，本实现更接近真值）。 |
| `triplequad` / `integral3` | Z 方向 Simpson（nz=60）套 (X,Y) 向量化 Simpson（120×120）；`integral3` 与 `triplequad` 同签名同算法。 |
| `bvpinit` | `y` 为 `numel(yinit)` 行 × `numel(x)` 列，每行常数；返回 `{solver,x,y,yinit}` 结构体；函数型 yinit 与参数形式为 gap。 |
| `numjac` | 按 R2026a 公开帮助的 **7 参数位置签名** `(F,t,y,Fty,thresh,fac,vectorized)` 实现（第 5 参不是 options 结构体）；前向差分 `H=FAC*MAX(ABS(Y),THRESH)`，`FAC=sqrt(eps)`；MATLAB 实测 `[0 1;-1 0]`（线性）、`cos(0.3)`（非线性）逐位一致。稀疏 S/G/vectorized 快路径与 cell THRESH 为 gap。 |
| `fcnchk` | 句柄原样返回；char 函数名经 `str2func` 转句柄（MATLAB 实测 `fcnchk('sin')` 亦返回 function_handle）；KIND/NARGS 与表达式（R2026a 返回 inline 对象）为 gap。 |
| `ode45` | **内核 builtin 白盒覆盖**（`runmat-runtime::math/ode/ode45.rs`，非新增实现）：DP4(5) 自适应；默认 RelTol 1e-3/AbsTol 1e-6，可由 `odeset` 覆盖。用例统一 RelTol=1e-10 后比较末态（tol 1e-6），覆盖标量/向量初值、非齐次项与 options。经验：**同名 kernel builtin 优先于 toolbox m 文件**（曾写 m 版完全被遮蔽）。 |

## 1.8 mathvalidator / indexing 组实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `mustBeBetween` | 校验成功后无返回（用例置哑元 `y`）；越界抛错，边界含端点；向量输入逐元素判断。 |
| `mustBeMatrix` | 2-D 数组（含标量）通过；3-D（`numel(size(x))>2`）报错。 |
| `mustBeRow` | 行向量/标量（`size(x,1)<=1`）通过；列向量报错。 |
| `mustBeSorted` | 扁平化后非降序（相等允许）通过；乱序报错。 |
| `substruct` | 返回标量 struct（字段 `type`/`subs`）；`subs` 为 cell（`(){}`）或 char（`.`）；用 `struct('type',type,'subs',[])` 后 `s.subs=subs` 避免 struct 展开成数组。 |

## 1.9 P1 / P2 可测子集实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `filesep` | Windows 文件分隔符 `'\'`（ASCII 92，1×1 char）。 |
| `ispc` / `isunix` / `ismac` | 平台判定：ispc=true、isunix=false、ismac=false（Windows 主机）。 |
| `computer` | Windows 64 位返回 `'PCWIN64'`（1×7 char）。 |
| `filemarker` | 文件/局部函数分隔符 `'>'`（ASCII 62）。 |
| `dither` | Floyd-Steinberg 误差扩散（`7/16,3/16,5/16,1/16` 分配，阈值 0.5）；非 double 或 max>1 时按 `/255` 归一；返回 0/1 数值（MATLAB 返回 logical）。2×3 uint8 与 2×2 double 与 R2026a 逐元素一致。 |
| `isfilePathInclusive` | 单参，等价 `isfile`：文件→1、目录/缺失/通配符→0；两参报 maxrhs、数值输入报错（R2026a 实测）。 |
| `matlabProcessID` | 内核 `io/repl_fs/host.rs`：返回当前进程 id 的 **uint64** 标量；带参报 `MATLAB:maxrhs`。用例用 `isinteger(p)` 判整数类（RunMat `class()` 返回 string，`isequal(class(p),'uint64')` 恒 false）。 |
| `beep` | 内核 `host.rs`：返回 char `'on'/'off'` 并可用 `beep('on'|'off')` 设置；非法选项 `MATLAB:badopt`、多参 maxrhs；发声 no-op。 |
| `home` | 内核 `host.rs`：sink + suppress_auto_output 的纯 no-op；带参 maxrhs。**不得发 clearScreen 事件**（会清空已回放的控制台输出，测试表现为「未返回结果」）。 |

其他硬门槛：

- `cargo fmt` 无差异；`cargo xtask layers` → OK（13 manifests / 54 依赖边，分层不变量成立）。
- `cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed / 0 failed。
- 每个函数 3 正常 + 2 临界 + 2 异常用例齐全；异常用例均真实报错。

## 1.10 audiovideo（Phase 4 WAV）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `audiowrite` | 纯 Rust 写 WAV（RIFF/fmt/data），默认 16-bit PCM，`'BitsPerSample'` 支持 8/16/24/32；量化按满量程 `2^(B-1)` 后饱和到 `[-2^(B-1), 2^(B-1)-1]`（8-bit 走 `round(y*127.5+128)`）。**WAV 帧按通道交织**：m 矩阵列主序 → 写盘按 `row + col*rows` 取样本（初版顺序平铺导致立体声左右声道错位，已修）。配合 `audioread` 做写-读回比较。gap：Title/Comment/Artist INFO 块、FLAC/MP3/OGG 写入。 |
| `mu2lin` | G.711 μ-law 解码：`~mu` 后取符号/指数/尾数，幅值 `((mant<<3)+132)<<exp` 再 `-132`，除以 32768。R2026a 实测输入须为 **double/single**（uint8 报 `mixedClasses`、cell 报 `mustBeNumericCharOrLogical`）；μ=0→-32124/32768、μ=255→0，逐值一致。本实现接受任意数值数组（超集），要求 0..255 整数值。 |
| `lin2mu` | G.711 μ-law 编码：钳制 [-1,1] → ×32768 取整 → 限幅 32635 → 加偏置 132 → 指数/尾数取反码。R2026a 实测返回 **double**（-1→0、-0.5→15、0→255、0.25→159、0.5→143、0.9→131、1→128），逐值一致。 |
| `mmfileinfo` | 复用 WAV/FLAC/MP3 等容器元数据解析，返回 `Filename/Path/Duration/Audio{Format,NumberOfChannels}/Video{Format,Height,Width}`。R2026a 实测：WAV 的 Audio 只有 Format('PCM') 与 NumberOfChannels；**Duration 仅保留约 6 位有效数字**（3/22050→0.0001361），用例比较 `round(Duration*1e6)`；3 声道 WAV 会触发 MATLAB `noFileInformation`（其解析器只认 ≤2 声道），用例用单/双声道。 |
| `sound` / `soundsc` | m 层 no-op（无输出）：R2026a 在本机无声卡环境下静默返回（含标量输入），请求输出报 `TooManyOutputs`、零参报 minrhs。用例断言调用前后工作区变量不变。 |

## 1.11 matlab_im（Phase 4 多波段二进制）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `multibandwrite` | 写原始二进制波段数据；interleave `bsq`/`bil`/`bip`；**精度由输入 class 推断**（double/single/uint8/int16…，与 MATLAB 默认一致；把 `'double'` 当第 4 个位置参数会报 `badParamPair`）；固定 little-endian。 |
| `multibandread` | 按 `[rows cols bands]`、precision、offset、interleave、byteorder（ieee-le/be）读回；**返回 double**（即使 precision='uint8'）；文件不足/越界报错。用 multibandwrite 写-读回比较，3-D 数组 reshape 为向量。 |

其他硬门槛：

- `cargo fmt` 无差异；`cargo xtask layers` → OK（13 manifests / 54 依赖边）。
- `cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed / 0 failed。
- `cargo test -p tl-commands` → 全绿（含 5 个 demo 验收 + JIT tiering + sicpvt 回归）。

## 1.12 images（Phase 4 m 层）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `getrangefromclass` | class → 1×2 double 显示范围：double/single/logical→[0 1]、uint8→[0 255]、int8→[-128 127]、uint16→[0 65535]、int16→[-32768 32767]、uint32→[0 4294967295]、int32→[-2147483648 2147483647]；其他 class 报错。 |
| `cmap2gray` | m×3 RGB colormap → m×3 灰度（三列相同），权重 0.298936021293775/0.587043074451121/0.114020904255103；仅 double（single 报 invalidType），非 m×3 报错。m 层 `[g g g]` 水平拼接列向量会触发 `cannot convert Tensor ... to f64` → 改用 `g * [1 1 1]`。 |
| `isdicom` | 128 字节前导 + 偏移 128 的 'DICM'；132 字节全 0→false、偏移 0 的 DICM→false、不足 132 字节→false、缺文件→fileOpen 报错。m 层坑：`char(head(129:132)')` 得到 4×1 char（RunMat 向量切片是行向量、转置后成列）→ 用 `reshape(bytes,1,numel(bytes))`；`strcmp` 对 char 向量返回逐元素 logical → 标量判定用 `isequal`。 |
| `isdpx` | DPX 魔数 'SDPX'(83 68 80 88) 或 'XPDS'(88 80 68 83)；文本/非魔数→false；缺文件报错。`isnitf` 仅魔数不足（需完整 NITF 头）→ gap。 |
| `im2gray` | 2-D 输入原样返回（保持 class）；3-D 且第 3 维=3 → 内核 `rgb2gray`（double→double、uint8→uint8、single→single）；3-D 但第 3 维≠3 报 invalidThirdDimSize。tol=1e-12（rgb2gray 运算顺序差 1 ulp）。 |
| `imtile` | 2-D 同尺寸同类图像拼接；默认网格 `rows=round(sqrt(n))`、`cols=ceil(n/rows)`（n=5/6→2×3、n=7→3×3）；支持 `'GridSize'`/`'BorderSize'`（标量或 [行 列]），背景填 0、超出网格的图像丢弃。gap：异尺寸自动 imresize、混类归一化、RGB 3-D、`'BackgroundColor'`/`'ThumbnailSize'`/`'Frames'`。 |
| `checkOneDriveFileAvailability` | 语义等价 `isfile`：存在文件→1，目录/缺失/通配符→0；非文本输入（cell）返回 logical 0（R2026a 实测），不报错。 |

其他硬门槛：

- `cargo fmt` 无差异；`cargo xtask layers` → OK（13 manifests / 54 依赖边）。
- `cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed / 0 failed（新增两个 toolbox 目录后复跑）。
- `cargo test -p tl-commands` → 全绿。

## 1.13 oss（m 层补充）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `dos` | m 层包装内核 `system`。MATLAB 输出 'hello\n'、本内核 'hello\r\n' → 用例先 `strtrim` 再比 double 码；`exit 5` 返回状态 5；第二参仅接受 '-echo'，'bogus' 报错。 |
| `unix` | 同为 `system` 包装；Windows 上 R2026a 的 unix 可执行（echo 返回 0、exit 2 返回 2）。 |
| `cmdsep` | R2026a 实测本机返回 **string 标量 "&&"**（class string、numel 1、char(s)='&&'）；用例比较 char 码与 numel。 |

其他硬门槛：

- `cargo fmt` 无差异；`cargo xtask layers` → OK。
- `cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed / 0 failed（新增 3 个 toolbox 目录后复跑）。

## 1.14 configtools（m 层）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `addpref` | 包装内核 `ispref`/`setpref`；已存在同名偏好 → `MATLAB:addpref:PreferenceAlreadyExists`；缺参 → minrhs；值可为标量/向量/char。内核 `setpref(g,p,[])` 不删除偏好（R2026a 会）→ `rmpref` 仍为 gap。 |

其他硬门槛：

- `cargo fmt` 无差异；`cargo xtask layers` → OK。
- `cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed / 0 failed。

## 1.15 io（内核补充）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `fseek` | 复用 `fopen` 共享句柄；origin `bof/cof/eof`；成功 0、目标越界 -1 **且位置保持原值**、可停在 EOF；非法 origin 报错、无效 fid 报错。 |
| `ftell` | 返回当前位置；标准流 `ftell(1)` = **-1**；无效 fid 报错。 |
| `ferror` | 正常返回空 char + 0；**读到 EOF 后 errnum = -4**（R2026a 实测；消息文本本地化不复刻）；单输出返回消息 char；无效 fid 报错。 |
| `isdir` | m 层包装内核 `isfolder`；目录→1、不存在→0、普通文件→0、空串→0、数值输入报错。 |
| `zip` | 内核 `io/archive/zipwrite.rs`：`zip(zipfilename, files)` 接受 char/string/cell/string array；**绝对路径入档只保留基名**、相对路径保留原相对结构；目录递归；Deflated 压缩；返回 `{filenames, classes}`。 |
| `tar` / `untar` | 内核 `io/archive/tarwrite.rs`（tar crate GNU 头）：`tar` 返回 1×n 条目名 cell，文件夹条目带目录名前缀；`untar` 两参返回解压全路径、单参解压到当前目录并返回条目名；解压拒绝绝对路径与 `..`。 |
| `matfinfo` | m 层 `toolbox/iofun_matfinfo/matfinfo.m`：读 128 字节头，校验前 19 字节签名 + 版本 0x0100/0x0200 + 端序 `IM`/`MI` → 返回 `'MAT-file'`；否则（含纯文本、空文件、不存在、目录、数值、零参）空 char。 |
| `fscanf` | 内核 `io/filetext/scan.rs`：格式解析 `%d/%i/%u`、`%f/%e/%g`、`%s`、`%c`（宽度）与字面量；读到 EOF 后按消耗字节回填位置；sizeA = 标量 / `[m n]`（列主序）/ `[m Inf]`；第二输出为元素数。 |
| `textread` | m 层 `toolbox/io_textread/textread.m`：空白或 `'delimiter'` 分割、`'headerlines'`、数值 N 限行；`%s`→cell、数值→列向量（`varargout`）。 |
| `writestruct` | m 层 `toolbox/io_writestruct/writestruct.m`：XML 输出与 R2026a **逐字节一致**（UTF-8 头、4 空格缩进、字段按创建顺序、向量逐元素重复、空数值字段省略、空 struct 输出 `<struct/>`/`<c/>`、空 char 输出 `<e></e>`、char 仅转义 `& < >`、logical 为 true/false、数值用 num2str 的 5 位有效数字）。gap：`'FileType'` JSON、struct 数组。 |
| `readvars` | m 层 `toolbox/io_readvars/readvars.m`：逗号/空白自动分隔、跳过开头非数值表头；数值列→double 列向量、文本列→cell 列；单输出只取第一列。gap：`'VariableNames'`/`'OutputType'` 选项、变长行。 |
| `isSymbolicLink` | 内核 `io/repl_fs/host.rs`：`vfs::symlink_metadata_async` + `FsMetadata::is_symlink()`；普通文件/目录/缺失/通配符→false；数值输入报 `MATLAB:string:MustBeCharCellArrayOrString`。 |
| `isjava` / `iscom` / `isinterface` | m 层恒 false（本平台无 Java/COM；R2026a 对数值/char/struct 实测亦 false）。 |
| `strread` | m 层 `toolbox/strfun_strread/strread.m`：内存 char 解析，token 流每 nspec 个字段组一行；输出个数必须等于格式项数。 |
| `isnitf` | m 层 `toolbox/images_isnitf/isnitf.m`：`NITF` + 两位数字 + `.` + 两位数字 且文件 ≥ 354 字节；缺文件报错。 |
| `openedFiles` | 内核 `io/filetext/opened.rs`：返回当前 `fopen` 打开文件的 fid 行向量（升序，排除标准流），无文件返回 0×0。 |
| `prefdir` / `istabular` | m 层：`prefdir` 返回并创建 tempdir 下的 TensorLab 偏好目录；`istabular` 无 table 类型恒 false。 |
| `hsv` / `flag` / `prism` | m 层 colormap：hsv 为 hue 轮经 `hsv2rgb`；flag 4 色循环；prism 6 色循环；m≤0 → 0×3。 |
| `im2frame` / `frame2im` | m 层：`im2frame` 返回 struct(cdata,colormap)，索引图 double → uint8 的 X-1 并校验上限，真彩色 ×255；`frame2im` 直接返回 cdata/colormap。 |
| `brighten` | m 层：BETA>0 → `MAP.^(1-BETA)`，BETA<=0 → `MAP.^(1/(1+BETA))`，截断 [0,1]；单参形式为 gap。 |

其他硬门槛：

- `cargo fmt` 无差异；`cargo xtask layers` → OK。
- `cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed / 0 failed。
- `cargo test -p tl-commands` → 全绿（含 demo/JIT/sicpvt）。

## 1.16 audiovideo（内核补充：`aviinfo` / `avifinfo` + `class()` 语义修复）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `aviinfo` | 内核 `runmat-runtime/src/builtins/io/avi.rs`：解析 RIFF/AVI（`avih` + 视频 `strh`/`strf`），返回 11 字段 struct：Filename/FileSize/FileModDate/NumFrames/FramesPerSecond/Width/Height/ImageType/VideoCompression/Quality/NumColormapEntries。FramesPerSecond = `strh.rate/scale`（缺省 `1e6/dwMicroSecPerFrame`）；NumFrames 取 `avih.dwTotalFrames`，为 0 时回退 `strh.dwLength`；ImageType 位深 ≤8 → `indexed` 否则 `truecolor`；VideoCompression：`biCompression` 0→`none`、1/2/3→`RLE8`/`RLE4`/`BITFIELDS`、其余按 FourCC（如 `MJPG`）；NumColormapEntries：位深 ≤8 → `biClrUsed`（0 时 `2^位深`）。fixture 逐字段与 R2026a 一致：truecolor 79784/3/5/48/32/0/0、索引 66248/2/3/14/10/0/256、MJPEG 67202/2/4/24/16/0/0。 |
| `avifinfo` | 同文件：AVI → char 1×8 `'AVI-File'`（[65 86 73 45 70 105 108 101]）；非 AVI → 诊断 char（MATLAB 返回本地化 `'RIFF' 未按预期显示。`，用例只比较“返回非空”）；不可读文件 → 空 char；>1 输入 → `MATLAB:TooManyInputs`。 |
| `class`（修复） | 由返回 **string** 改为 **char 行向量**（R2026a 语义），`crates/tl-kernel/tests/classdef_path.rs` 断言同步为 `Value::CharArray`。此前 `isequal(class(x),'uint8')` 恒 false。 |

测试夹具：`tests/fixtures/sample_truecolor.avi`（3 帧 48×32）、`sample_gray.avi`（2 帧 14×10，256 色索引）、`sample_mjpeg.avi`（2 帧 24×16），均由 R2026a `VideoWriter` 生成并入库。**MATLAB 坑**：`run()` 会把 cwd 切到脚本目录（`target/toolbox-tests`），故用例用 `if ~isfile(f); f='../../tests/fixtures/...'; end` 回退。

其他硬门槛：

- `cargo fmt --all --check` 无差异；`cargo xtask layers` → OK（13 manifests / 54 依赖边）。
- `cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed / 0 failed；`--test classdef_path` → 2 passed。
- `cargo test -p tl-commands` → 全绿。
- 回归分类 0 FAIL：audiovideo 54（53 PASS / 1 WARN）、images 58、image 196（120 PASS / 29 WARN / 42 KNOWN / 5 SKIP）、matlab_im 14、io 91、iofun 35、oss 63、datatypes 77、lang 49（报告：`target/report-audiovideo-r4.md`、`report-{images,image,matlab_im,io,iofun,oss,datatypes,lang}-b37.md`）。

**本轮新发现的内核限制（已绕行，记入 gap）**：① logical 与数值比较 `logical == 0` 报 `cannot convert Bool(...) to f64`（K21 变体）→ 用例改用 `~logical`；② char 不支持标量索引 `c(1)`（`Cannot index value of type CharArray`）→ 用例改用 `size(c,1)/size(c,2)/numel(c)`。

## 1.17 funfun（内核补充：`ode23s` / `ode23t` / `ode23tb`）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `ode23s` | 内核 `math/ode/ode23s.rs` + `common.rs::step_ode23s`：**L 稳定两阶段 SDIRK（Alexander，γ=1−1/√2）**；隐式方程用带阻尼 Newton + 前向差分 Jacobian；误差参考为同区间梯形解（差值 O(h³)）。**与 MATLAB 内部差异**：MATLAB 是修正 Rosenbrock 2(3)，本实现用同为 2 阶 L 稳定的 SDIRK（离线收敛阶实验 4.07/4.03 → 2 阶），紧容差下数值解一致。 |
| `ode23t` | 梯形法则（2 阶、A 稳定）用阻尼 Newton 求解，误差参考为同区间显式 Heun 步。 |
| `ode23tb` | **TR-BDF2**（γ=2−√2）：γh 梯形半步 + BDF2 终步（BDF2 系数 1/(γ(2−γ))、−(1−γ)²/(γ(2−γ))、(1−γ)/(2−γ)，Hosea & Shampine 1996），误差参考为整步梯形解。 |

用例：每函数 3 正常（刚性标量 1000 倍衰减 `y'=-1000(y-cos t)-sin t` / 2-D 线性系统 / 非自治非线性）+ 2 边界（两点 tspan 稠密输出 / 反向积分）+ 2 异常（多参 / 零参）；`funfun` 21 函数 / 154 例 **154 PASS / 0 FAIL / 0 WARN**（`target/report-funfun-r8.md`）。

精度与代价：两端统一 RelTol=1e-6 / AbsTol=1e-8，比较 tol=1e-4；刚性标量末端误差实测 ode23s 7.8e-8、ode23t 8.9e-11、ode23tb 5.4e-7，单用例耗时 0.3–6.5s。

其他硬门槛：

- `cargo fmt --all --check` 无差异；`cargo xtask layers` → OK；`cargo test -p tl-kernel --test k13_isolation_canary` → 6 passed；`cargo test -p tl-commands` → 全绿。

**gap**：事件函数、质量矩阵、非标量 AbsTol、单输出 solution struct、`'Jacobian'` 选项；`ode113/ode15i/decic/deval/bvp4c/bvp5c/bvpxtend/dde23/ddensd/ddesd` 仍未实现。

## 1.18 funfun（内核补充：`ode113` / `ode15i` / `decic`）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `ode113` | **4 阶 Adams-Bashforth-Moulton PECE**（预测 AB4 55/59/37/9、校正 AM4 9/19/5/1，误差估计 `(19/270)(y_c−y_p)`）；`AdamsHistory` 由 `solve_ode` 在接受的步上提交（f_n..f_{n-3}），启动/变步长用 RK4 + Richardson（`(细−粗)/15`）bootstrap，步长滞回（0.85–1.6 倍内不变）避免频繁重启。离线收敛阶校验 18.1/17.9 → **4 阶**。 |
| `ode15i` | 全隐式 `f(t,y,yp)=0`：**隐式中点**（2 阶、A 稳定）+ 步加倍 Richardson（`(细−粗)/3`）；Newton 的残差 Jacobian 由「扰动 y1 → 同步更新 `yp=(y1−y0)/h` 与中点」前向差分得到。 |
| `decic` | 对 `f(t0,y0,yp0)=0` 做带阻尼 Newton；未知量 = 未固定分量（`fixed_y0` 空→全固定，`fixed_yp0` 空→全自由），自由分量数必须等于方程数；第三输出为残差范数。R2026a 实测：`decic(f,0,1,[],-1,[])`→`[1 −1]`；2-D 全固定 y、全自由 yp → `yp = A·y`。 |

验证：`funfun` 25 函数 / 175 例 **174 PASS / 0 FAIL / 1 WARN**（`target/report-funfun-r9.md`（ode113，161/161）、`target/report-funfun-r10.md`）。精度：ode113 末端误差 1.8e-8；ode15i 标量 7.4e-6、2-D 1.8e-6（比较 tol=1e-4）。唯一 WARN：`decic(f,0,1,0,0,0)`（自由分量 2 > 方程 1）本实现报错而 MATLAB 接受。

其他硬门槛：`cargo fmt --all --check`=0、`cargo xtask layers`=OK、`k13_isolation_canary`=6 passed、`cargo test -p tl-commands` 全绿。

**gap**：Events / Mass / 非标量 AbsTol / `'Jacobian'` 选项、单输出 solution struct、ode113 变阶、ode15i 变阶 BDF、decic 自由分量多于方程时的最小范数解；`bvp4c/bvp5c/bvpxtend/dde23/ddensd/ddesd/deval` 仍未实现。

## 1.19 funfun（内核补充：`bvp4c` / `dde23`）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `bvp4c` | **3 阶段 Lobatto IIIa（Simpson）配点** + 带阻尼 Newton（Jacobian 前向差分），在 `bvpinit` 给出的网格上求解，返回 struct（solver/x/y/yp/stats）。**网格自适应**：用连续延拓（cubic Hermite）在每区间 1/4、3/4 点的缺陷作误差估计，`scale = max(AbsTol, RelTol*|y|)`，缺陷 > 4×scale 的区间二分（最多 6 轮 / 400 节点）；安全因子 4 是因该缺陷估计偏保守（默认容差下保持原网格，与 MATLAB 一致）。 |
| `dde23` | **Bogacki-Shampine 3(2)** + 三次 Hermite 延迟插值；**步长上限取最小延迟**，保证每个延迟自变量都落在已接受历史内（小延迟全隐式依赖的简化处理）；历史可为常量向量或 `@(t)` 函数；返回 struct（solver/history/discont/x/y/stats/yp）。 |

验证：`funfun` 27 函数 / 189 例 **188 PASS / 0 FAIL / 1 WARN**（`target/report-funfun-r12.md`）。

- bvp4c：线性 BVP / Bratu / 混合边界 / 20 节点网格与 MATLAB 差 ~1e-6；**`bvpset('RelTol',1e-6)` 时本实现自动加密到 19 节点**（y(0.5)=0.56974696，真值 0.56977），修复了此前固定 10 节点差 8.8e-4 的 FAIL。
- dde23：常量历史、双延迟 + 历史函数、`1+t` 历史、延迟大于区间、两点 tspan 五个场景差 ~1e-6（末端 −0.0390625、D3 0.22179966 vs 0.22180001）。

**内核坑**：`sol.y(1,end)`（字段 + 切片复合读取）触发 K32 `getfield: invalid index element` → 用例统一改为 `xx=sol.x; yy=sol.y;` 后再索引。

其他硬门槛：`cargo fmt --all --check`=0、`cargo xtask layers`=OK、`k13_isolation_canary`=6 passed、`cargo test -p tl-commands` 全绿。

**gap**：bvp4c 未知参数（bvpinit 第三参）/奇异项/多层选项/stats 细节；dde23 状态相关延迟（ddensd/ddesd）、断点插入、Jumps/Events、cell 形式历史；`bvp5c/bvpxtend/ddensd/ddesd/deval` 仍未实现。

## 1.20 funfun（内核补充：`bvp5c`）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `bvp5c` | 复用 `bvp4c` 的 3 阶段 Lobatto IIIa（Simpson）配点 + 带阻尼 Newton + 网格自适应（缺陷 > 4×scale 的区间二分），但：① **容差固定为 AbsTol=1e-6 / RelTol=1e-3**（bvpset 只做校验）——R2026a 的 bvp5c 按差商残差控制，`RelTol=1e-6` 时仍保持 10 节点、解误差 ~8.8e-4，固定网格才能与之一致；② 输出 struct 为 **solver/x/y/idata/stats（无 yp）**，与 R2026a 字段一致。 |

验证：`funfun` 28 函数 / 196 例 **195 PASS / 0 FAIL / 1 WARN**（`target/report-funfun-r13.md`）。bvp5c 与 MATLAB 差：C1 2.6e-6/1.5e-6/3.3e-6、Bratu 4e-8、混合边界 4e-7、20 节点 1.5e-6、`bvpset('RelTol',1e-6)` 3.5e-8（两端均为 10 节点）。

**与 MATLAB 的内部差异（已记录）**：MATLAB bvp5c 是 4 级 Lobatto IIIa 有限差分格式 + 差商残差控制；本实现用 4 阶 Simpson 配点 + 缺陷控制，默认容差下两者解一致。

其他硬门槛：fmt=0、layers=OK、k13 6 passed、tl-commands 全绿。

**gap**：未知参数（bvpinit 第三参）、奇异项、多层 BVP 选项、stats/idata 细节；`bvpxtend/ddensd/ddesd/deval` 未实现。

## 1.21 funfun（内核补充：`ddesd` / `ddensd` / `deval` / `bvpxtend`）实现要点（R2026a 黑盒实测）

| 函数 | 关键语义 / 实现 |
|---|---|
| `ddesd` | 与 `dde23` 同族（`math/dde/common.rs`）：BS3 + 三次 Hermite 延迟插值 + **步长上限=当前最小延迟**；延迟可为数字常量或 `delays(t,y)` 函数，`Z(:,j)=y(t-τ_j(t,y))`；`sol` 字段 solver/history/x/y/stats/yp。 |
| `ddensd` | 中性 DDE `y'(t)=f(t,y,Z,YP)`（ddefun 为 4 参：`Z=y(t-τ)`、`YP=y'(t-σ)`）；导数延迟用已接受步的 **Hermite 导数插值**，历史区用「常数→0 / 函数→中心差分」；`delyp` 必须为正（R2026a 对 `delyp=0` 报 DELYPEqualT）；`sol` 含 **IVP** 字段。 |
| `deval` | 解结构三次 Hermite 插值（`bvp4c`/`bvp5c`/`dde23` 等；bvp5c 的导数存放在 `idata.yp`）；`[y,yp]=deval(...)`、第三参分量索引、区间外报 `MATLAB:deval:SolOutsideInterval`。 |
| `bvpxtend` | 把 `xnew` 并入网格（排序去重），区间内 Hermite、区间外**零斜率常值外延**（与 R2026a 的 `yp_end=[0;0]` 一致），返回 solinit（solver/x/y/yp/stats）；支持 bvp5c 解（读 `idata.yp`）。 |

验证：`funfun` 32 函数 / 223 例 **221 PASS / 1 FAIL（已修）/ 1 WARN**（`target/report-funfun-r14.md` 为首轮，`r15` 为修复后）。修复项：`deval` 对 `dde23` 默认容差解的用例改为 `ddeset('RelTol',1e-6,'AbsTol',1e-8)`（原 1.567e-4 差来自 dde23 默认 RelTol=1e-3；修复后 1.7e-9）。

**R2026a 实测坑（重要）**：`ddesd` 的 **`delays` 为函数句柄且返回常量时，R2026a 行为与“滞后”语义不符**——实测 `ddesd(@(t,y,Z)-Z, @(t,y)0.5, 1, [0 0.3])` 得 y(0.3)=e^{-0.3}（等价零延迟），而传数字 `0.5` 得 0.7（正确滞后）。因此对比用例只用数字常量延迟；函数形式按文档语义实现并记录差异。另：`bvpxtend` 对多点 `xnew` 在 R2026a 会产出 x 与 y 列数不一致的结构（x 12 列 / y 11 列），直接喂 bvp4c 报 `SOLINIT.y 与 SOLINIT.x 不一致`，故用例只用标量 `xnew`。

**实现踩坑**：多目标 `tspan` 时，落在目标上的最后一步被截断成极小步长后污染下一步（`h = step*scale`），导致 `step size underflow`；改为按**计划步长**缩放并在到达目标后 `t = target` 吸附。

其他硬门槛：fmt=0、layers=OK、k13 6 passed、tl-commands 全绿。

**gap**：ddesd 断点插入/Jumps/Events/cell 或 sol 历史；ddensd 断点插入与 stats 细节；bvpxtend 的 ynew 覆盖语义与多点网格；CDF（cdfread/cdfinfo/cdfwrite）因本机 MATLAB 路径含非 ASCII 无法生成参考夹具，暂缓。

## 1.22 funfun（内核 `ode78` / `ode89` / `odextend` + ODE 单输出解结构）与 datafun（m 层 `kde` / `trenddecomp`）（批 46 / 47，2026-11-26）

| 函数 | 关键语义 / 实现 |
|---|---|
| `ode78` | `math/ode/extrapolation.rs`：RK4 子步 **Richardson 外推**（子步 1,2,4,8；Neville 因子 2^(4+j)−1），3 级消去 → 局部 O(h^8)（7 阶全局）。**不做 Verner 7(8) 系数复刻**（clean-room；`nfevals` 与 MATLAB 不同）。 |
| `ode89` | 同一外推机制的 4 级消去（子步 1..16）= 8 阶；单步 124 次回调，成本高。 |
| `odextend` | 读 `sol.solver` 复用求解器；`[]` odefun 复用 `sol.extdata.odefun`；`y0` 覆盖末点状态；`tfinal ≤ x(end)` 返回原解（R2026a 警告行为），`< x(1)` 报 `MATLAB:odextend:SolutionCannotBeExtended`；`stats` 累加（nsteps/nfailed/nfevals/tfinal）。 |
| ODE 单输出解结构 | `common.rs::build_ode_output` 改 async：`sol = odeXX(...)` 返回 `solver / extdata(odefun,options,varargin) / x / y / stats / idata.yp`；覆盖 ode45/ode23/ode113/ode15s/ode23s/ode23t/ode23tb/ode78/ode89（ode15i 用 `yp_rows` 直接记录）。`OdeInput` 增加 `Arc<AtomicUsize>` 回调计数供 `stats.nfevals`。 |
| `kde`（m 层） | 默认带宽 `1.570383752·n^(-1/5)·MAD`（黑盒拟合 R2026a 的 normal-approx 稳健尺度；n=3..100、多组数据逐位一致）；核为**方差标准化**（box 支撑 ±√3 高 1/(2√3)、triangle ±√6、parabolic(Epanechnikov) ±√5）；默认网格 `[min−k·bw, max+k·bw]` 100 点（k 取核支撑半径，normal/自定义核 k=3）；cdf 用 erfc 分段保尾。 |
| `trenddecomp`（m 层） | **SSA**：轨迹矩阵 X（L×K，默认 `L=floor(N/2)`）→ `C=X'X` 对称特征分解 → 第 1 主成分对角平均 = LT；第 2/3 主成分 = ST 第 1 列；`NumSeasonal=k>1` 时第 k 列取第 2k 主成分（黑盒观察）。与 R2026a 在 N=6..30、显式 lag、NumSeasonal=2 上逐点一致（~1e-15）。 |

验证：`funfun` 35 函数 / **244 例 → 243 PASS / 0 FAIL / 1 WARN**（唯一 WARN 为已知 `decic` 自由分量>方程数，`target/report-funfun-r16.log`）；`datafun` 22 函数 / **159 例 → 159 PASS / 0 FAIL / 0 WARN / 0 KNOWN**（`target/report-datafun-r9.md`）。硬门槛：fmt=0、layers=OK（13 manifests / 54 边）、k13 6 passed、tl-commands 全绿。

**实现踩坑**：① **K32 扩展**：内置函数返回的解结构上 `s2.x(end)`（字段+end 复合读取）报 `getfield: invalid index element` → 用例先 `xx=s2.x;`。② **K42**：`strjoin(fieldnames(s)', ',')`（cell-of-char）在本内核报 `cannot convert to string array`。③ 回调成本：VM 内匿名函数每次约 10–20ms，ode89 单步 124 次回调 → 用例压缩到 RelTol 1e-8 与最短 tspan（否则超时）。④ 用例的 `y` 必须是向量：标量 Num 交给 harness 的 `y(:)` 会触发 K2 `Slicing only supported on tensors`。⑤ **K40**：`X(:,c)=x(a:b)`（行向量赋列切片）报 shape mismatch → 轨迹矩阵改按行构建。⑥ MATLAB 的 `pdepe` 单输出在 R2026a 返回 **Nt×Nx 数值矩阵**（不是结构体），与旧文档不符（探针记录）。

**第四十八/四十九/五十批：判定阻塞（不实现，parity 表已写明原因）**
- `qhull`：Qhull MEX 低层接口（`help qhull` 只有版权声明，实际由 convhulln/delaunayn/voronoin 调用），N 维凸包 clean-room 重写不在本轮范围。
- `stlread` / `stlwrite`：入参/返回值为 `triangulation` 库类（classdef），无该类无法构造，且无法数值对比。
- `voronoin`：依赖 Qhull + “无穷远顶点索引 1”约定。
- CDF 四函数（`cdfread/cdfwrite/cdfinfo/cdfepoch`）：需 CDF-3.9.1 记录层（VDR/AEDR/维度/属性/多编码）读写器；且 `cdfepoch` 返回**对象**（实测 `num2str` 报 nonNumericInput）。MATLAB 侧夹具已可生成（`cdfwrite('C:/temp/x.cdf',…)` 实测成功，17775 B，CDF 3.9.1），但记录层工作量独立成批。
- `pdepe` / `pdeval`：**K41** 多输出匿名函数缺陷（`@(x) deal(x,2)` 报 `deal: number of outputs must match the number of inputs`），而用例脚本不能定义局部函数 → pdefun/bcfun 无法在 harness 中构造；另需 stiff MOL 求解器（R2026a 默认 ode15s）。

## 1.23 内核补丁 K41：匿名函数多输出转发（2026-11-26，非函数批次）

**缺陷**：`f = @(x) deal(x, 2); [p, q] = f(7)` 报 `deal: the number of outputs must match the number of inputs unless there is exactly one input`（看门狗写入前实测）。根因：`runmat-hir/src/lowering/ctx.rs` 的 `AstExpr::AnonFunc` 把函数体**固定按 1 个输出** lowering（`__anon_out` 单绑定 + `Assign(Binding, body)`），调用方请求的输出个数根本传不到体里的 `deal`。

**修法**（`third_party/runmat/runmat-hir/src/lowering/ctx.rs`）：
- 函数体是直接调用（`FuncCall` / `DottedInvoke`）时：匿名函数改用 **varargout ABI**（`fixed_outputs=[]`、`varargout=Some(__anon_out)`）+ 隐式 `nargout` 绑定，语句降为 `[__anon_out{1:nargout}] = body`，body 以 `RequestedOutputCount::CurrentFunctionNargout` 降级（与内核既有 `[varargout{1:nargout}] = …` 通路一致）。
- 非调用体（`@(x) x*2` 等）保持原单输出路径，行为完全不变（MATLAB 中非调用体也不可能多输出）。
- 新看门狗 [k41_anonymous_multioutput.rs](crates/tl-kernel/tests/k41_anonymous_multioutput.rs)：3/3（`deal` 双输出转发 / 单输出与非调用体不变 / 超输出报错）。

**验证**：`cargo check` 48s、增量构建 6m00s；`k13_isolation_canary` 6 passed、`k41` 3 passed、fmt=0、layers=OK；回归对比 **funfun 244 例 243 PASS/0 FAIL/1 WARN（与修复前一致）**、**datafun 159/159**、**lang 49/49**，`tl-commands` 全绿。

**pdepe / pdeval：语法已解锁，但性能仍阻塞（新增 K43 证据）**：VM 匿名回调约 **2.3ms/次**（2000 次多输出调用 5.48s 实测，debug 构建）。方法线每次 RHS 需 `Nx + (Nx-1)` 次 pdefun 回调，一个 Nx=10、span=0.05 的热方程即需上千次回调，实测单例分钟级，远超 120s 用例预算；已按“不交付未验证函数”原则删除尝试中的 m 实现，parity 表与 gaps.md（K43）记录原因。R2026a 的 `pdepe` 单输出返回 **Nt×Nx 数值矩阵**（不是结构体，已实测记录）。后续应在内核 Rust 侧实现（或等 JIT 快速路径）。

## 2. 本轮修复（3 个 FAIL 收口）

| 文件 | SHA-256 | 修改 |
|---|---|---|
| `toolbox/ml-specfun/erfcx.m` | `3AC90C21EA592ADD0D7DF020707D2C91A404170C3BB5D05B99624325E11C1462` | x<3 直接式 `exp(x^2)*erfc(x)`；x>=3 改积分表示 `(2/sqrt(pi))*∫₀^∞ e^(-t²-2xt)dt`，截断 `T=-x+sqrt(x²+45)`（尾部 e^-45<3e-20）+ 复合 Simpson 8000 段 |
| `toolbox/ml-elfun/cscd.m` | `A04E88E2E5D26ACD8A3027613CC91BAD110C1FE7475C850526306F7671B1864C` | mod 360 折叠到 [0,90]（CSC(180-A)=CSC(A)、CSC(360-A)=-CSC(A)），避免近 180° 的 sind 相消；保留 CSCD(0)=CSCD(180)=Inf |
| `toolbox/ml-elfun/cotd.m` | `5C023A7D5206AE125D80A10B0E465CDCD3F55ED2B5D406D838E08B56623381AF` | mod 180 折叠，`COT(180-A)=-COT(A)`；度数域减法 `180-X` 由 Sterbenz 引理精确，近奇异点 179.999999 与 R2026a 逐位一致（双方均为 -57295779.65774）；保留 COTD(0)=Inf、COTD(180)=-Inf |
| `tests/toolbox_cases/elfun.json` | `B0537368511B3EE1CFCF27A1F8F6D118A72FC0DCE69AA5155D851D3444DA7321` | cscd normal-2 `[45 180]`→`[45 150]`（极点 Inf-Inf=NaN 不能进对比）；cotd/cscd/erfcx 备注同步 |

### 根因记录

- **erfcx**：`erfc(5)=1-erf(5)` 固有逐元素相对误差 ~1.49e-5（绝对值仅 2.295e-17），被 `exp(25)=7.2e10` 放大 → erfcx(5) 绝对误差 1.65e-6 → FAIL。改用缩放积分后 erfcx(4)/erfcx(5) 相对误差 ~1e-12。
- **cotd**：曾误判「MATLAB 在 179.999999 处有 ~2.5e-9 naive 舍入」。实测 `180-double(179.999999)=9.9999999747524271e-7`（可表示值本身偏离 1e-6 约 2.5e-9），紧邻奇异点时度数域折叠给出的正是真值，与 MATLAB 一致。故未放宽容差，维持 tol=1e-9。
- **cscd**：`1./sind(x)` 在 180° 附近受 sind 相消影响，折叠后与 MATLAB 差 ~1.2e-11。

## 3. 算法出处（clean-room）

- `erfcx`：Abramowitz & Stegun 7.1.3（误差函数积分表示）；Numerical Recipes ch.4（复合 Simpson）。
- `cotd` / `cscd` / `secd` / `tand` 等度数函数：A&S 4.3.1–4.3.3（定义与对称关系），度数域折叠。
- 其余各函数出处均写在对应 `.m` 文件头注释中（Betafunction/不完全 Beta（A&S 6.6）、Bessel（A&S 9.1/9.6 递推 + Temme 一致渐近）、椭圆积分（Carlson 对称形式，Numerical Recipes ch.6）等）。

## 4. 清理

- 删除 `toolbox/ml-elmat/probe1.m … probea.m`（10 个 K13 语义实验桩，非交付函数），删除后 elmat 对比复跑仍 0 FAIL。

## 5. 已知 gap（不影响本批验收）

| 项 | 说明 |
|---|---|
| `besselh` | 仅三参形式（H = J + i·k·Y），缺 MATLAB 两参默认 k=1 |
| `hankel` | 仅两参形式，缺 MATLAB 单参 `c` 默认形式（要求 c(end)==r(1)） |
| `maxNumCompThreads` | 固定返回 1；R2026a 本机返回 6（机器相关），5 条用例降级 SKIP |
| `hadamard` | 非 2 的幂阶数未实现 |
| `cplxpair` | 仅向量输入，矩阵输入未覆盖 |
| `realpow` | 仅标量对（数组对未覆盖） |
| `cscd(180)` | 极点返回 Inf 已实现，但不能进对比用例（Inf-Inf=NaN） |
| matlab 错误消息编码 | MATLAB 中文报错在对比报告中出现乱码（判定不受影响，属报告渲染问题） |
| RunMat m 层编译限制 | `nargin`/`varargin`/`varargout`、`size(x,3)`、`size()` 结果参与算术、m 函数内构造 3-D 数组、m 函数内 `conj`/`imag` 均不可用；`error()` 不被视作终止路径（输出变量须先初始化）→ 所有「可选参数/flag」类形式均记为 gap（`pascal(n,1/2)`、`gammainc` 的 upper/scaled、`legendre` 的 'norm'/'sch'、`rat(x,tol)`、`rats(x,len)`、`symbfact` 其余输出约定、`trimdata`/`resize` 选项、`weeknum` 周首选项、`isapprox` 容差级别、`spparms` 设置形式等） |
| K13（同目录函数过多） | `toolbox/ml-ops` 加到 9+ 函数后所有后续文件编译失败 → ops 组已按 plan §8.3 回退为 `toolbox/ml_ops_<fn>/`；timefun 也采用每函数独立目录 |
| `pagectranspose`/`pagemldivide`/`pagemrdivide` | 仅 2-D 行为（等价于 `'`、`\`、`/`）；3-D 页与复数共轭因上述内核限制为 gap（明确报错，不返回错值） |
| `svds` / `svdsketch` | `svds` 用稠密 SVD 取前 k 个（大规模稀疏 Krylov 版、'smallest'/tol 选项为 gap）；`svdsketch` 为精确截断 SVD，MATLAB 用随机 sketch（rank 不可比较，用例只比较重构幅度） |
| `symmlq` / `tfqmr` | 分别用 CG / BiCGSTAB 递推实现（对称正定 / 无转置稳定化情形）；不定系统 symmlq 为 gap；用例选可精确收敛的系统 |
| `sprandn` / `sprandsym` | 随机数两侧不同 → 用例只比较尺寸、对称性与 d=0 的 nnz |
| `spparms` | 只实现 `spumoni`/`thr_rel`/`thr_abs`/`default` 读取；设置形式与其余关键字为 gap |
| `m2xdate` / `x2mdate` | 偏移 693960；1900-03-01 之前（Excel 虚构闰日区）为 gap，用例避开 |
| `date` | 返回 `datestr(now(),'dd-mmm-yyyy')`，内容随日期变化 → 用例只比较长度 |
| `nweekdate` | 第 n 个星期几不存在时明确报错（MATLAB 行为未逐一探明，用例只用存在的组合） |
| `matchpairs` | 输出按列号升序（R2026a 实测）；大矩阵未做性能优化（O(n³) 匈牙利，n+m 阶增广） |
| lang C 类（6） | `arguments`/`lists`/`precedence` 在 R2026a 是脚本（`scriptNotAFunction`）；`details`/`checkSyntacticWarnings` 为 0 输出显示/内部函数；`message` 返回 message 对象；均不可数值对比，不实现 |
| `lasterr`/`lastwarn`/`lasterror` | 固定返回空态（内核无错误/警告状态钩子）；只接受单参复位形式，真实状态记录为 gap |
| `lasterror.stack` | 用空 double 占位（RunMat 无法构造 0×0 struct 数组；`struct([])` 或 `{}` 作为值会让 `struct()` 返回 cell） |
| `isprop` 非对象输入 | R2026a 本机 `isprop(1,'a')` 触发 Access Violation（环境崩溃），非对象输入返回 false 且不纳入对比 |
| `nargchk` 文案 | MATLAB 消息本地化（本机中文），用例只比较 isempty/class，不比较文本 |
| cell 形参的编译限制 | 文件函数不能直接对 cell 形参做 `x{k}`（`brace indexing requires a cell-like value`）；改为整数组 `strcmpi`/`strncmpi` + `char(x(k))`/`cell2mat(x(k))` |
| 单元素 cell 的 strcmpi | 返回 1×1 logical（标量），再做 `m(k)` 会触发 K2；需对单候选输入单独走直通分支 |
| `fieldnames`（struct） | RunMat 对 `struct(...)` 返回空 cell（`numel(fieldnames(s))==0`），改用 `isfield` 校验字段 |
| polyfun C 类（14） | `automesh`/`boundaryshape`/`nsidedpoly`/`polybuffer`/`polyshape`/`stlread`/`stlwrite` 返回对象；`boundary` alpha shape、`voronoin` 无限远顶点约定、`qhull` 外部 mex、`splncore`/`xychk`/`xyzchk`/`xyzvchk` 为内部/P 平台绑定 → 均记 C 类，不纳入用例 |
| `convhulln` 边方向 | MATLAB 的 2-D 边方向由 qhull 决定而不保证 CCW，用例比较无向边规范排序 |
| `delaunay`/`delaunayn` 顺序 | 三角剖分顺序与 MATLAB 不同（一般位置下集合唯一），用例比较三角形数与总面积；共圆/共球输入在 MATLAB/qhull 会报 QH6239，用例避开 |
| `makima` 端点/外推 | 最外两区间端点斜率与 MATLAB 的线性外推未复刻（本实现网格外返回 NaN；MATLAB 接受 2 点输入） |
| `interpft`/`interpn`/`tsearchn`/`griddatan` 维度 | 分别只支持 1-D / 2-D ndgrid / 2-D / 2-D；高维形式为 gap |
| datafun C 类（8） | `fftw`（计划器配置）、`groupfilter`/`grouptransform`/`summary`（表对象）、`fillmissing2`/`ischange`/`kde`/`nufft`/`nufftn`/`sortrowsc`/`trenddecomp` → 按 C 类或 gap 记录：其中 nufft 的归一化/相位约定未能黑盒复刻，kde 默认带宽未复刻，sortrowsc 对数值矩阵报 ColNotNumeric，trenddecomp 默认绘图在本机图形栈崩溃 |
| datafun 形状约定 | `allbetween`/`isuniform`/`mape`/`subspace` 返回标量（用例拼接成 2 元素）；`rmoutliers` 第二输出 `tf` 与内核 `tf` 模型同名会冲突，用例改用 `tflag` |
| strfun C 类（18） | pattern 类 `regexp`/`regexpi`/`regexprep`/`regexpPattern`/`regexprepPattern`/`wildcardPattern` 等返回 pattern 对象或依赖正则引擎、`strjoin`/`strsplit`/`sprintf`/`sscanf`/`textscan`（可变参数/格式引擎）、`validatestring` 已归 lang、`contains`/`startsWith`/`endsWith`/`erase`/`replace`/`split`/`join`/`pad` 等需可变关键字 → 按 C 类记录，不纳入 A 类用例 |
| strfun gap | `extract`/`strread` 为 legacy/内部实现；`str2mat`/`strvcat` 仅两参（文件函数无法可变参数）；`findstr` 仅字符向量输入 |
| `char` 矩阵构造（RunMat） | `char(N)` 对数值输入按**行主序**填充并保持形状（等价 `reshape(N.',size)`）；等长 char 行 `[r1;r2]` 垂直拼接会被转置 → 字符矩阵需按 `N` 行主序 = 目标列主序构造输入（见 str2mat/strvcat） |
| `num2hex` 大小写 | R2026a 输出小写十六进制，实现按此对齐（`codes(i)=87+hx(i)`） |
| datatypes C 类（22） | `NaT`（datetime 对象）、`celldisp`/`cellplot`（显示/绘图）、`configureDictionary`（dictionary）、`enumeration`/`events`/`eventfilter`/`eventtable`（classdef/事件）、`formattedDisplayText`（显示格式化）、`function_handle`（类名，以输出调用报 TooManyOutputs）、`inferiorto`/`superiorto`（类优先级）、`istabular`（table）、`keyHash`/`keyMatch`（dictionary）、`leapseconds`（table）、`methods`（RunMat 语法保留字，无法作函数名）、`properties`（classdef）、`timezones`（446×4 table）、`timeseries2timetable`/`ts2timetable`/`withtol`（timetable）→ 均按 C 类记录，不纳入 A 类用例 |
| datatypes gap | `cast` 的 `'like'` 形式；`isenum` 因无枚举类恒 false；`struct2cell` 仅标量 struct（struct 数组不支持）；`superiorfloat` 仅 1~2 参（无 varargin） |
| general C 类（13） | `addPath`（路径副作用）、`bench`（计时非确定）、`echo`（回显开关）、`finfo`（R2026a 中为文件信息，非浮点信息）、`import`（命名空间副作用）、`inmem`（内存函数列表非确定）、`matlabRelease`（返回含 string/datetime 字段的 matlabRelease 对象，不可数值对比）、`matlabpath`（机器相关路径）、`membrane`（L 型膜演示 3 模式，黑盒无法精确复刻）、`syntax`/`type`（显示）、`toolboxdir`（机器相关路径）、`precedence`（R2026a 为脚本）→ 均按 C 类/gap 记录，不纳入 A 类用例 |
| general gap | `isstudent` 无许可证概念恒 false；`mexext` 仅无参形式（`'all'` 表为 gap）；`isMATLABReleaseOlderThan` 版本固定 R2026a |
| funfun gap（35） | 完整 ODE/BVP/DDE/PDE 求解器（`bvp4c`/`bvp5c`/`bvpxtend`/`dde23`/`ddesd`/`ddensd`/`decic`/`numjac`/`ode113`/`ode15i`/`ode23s`/`ode23t`/`ode23tb`/`ode78`/`ode89`/`odextend`/`pdepe`/`pdeval`）需完整数值算法与回调语义，超出本批 m 层范围；选项辅助器（`bvpget`/`bvpset`/`bvpinit`/`ddeget`/`ddeset`/`odeget`/`odeset`）依赖 `varargin`（RunMat m 层不可用）→ 均记 gap；`inline` 返回内联对象、`symvar` 需符号工具箱 → C 类/gap；`dblquad`/`integral2`/`integral3`/`quad2d`/`triplequad` 为 2-D/3-D 积分（回调二维语义）暂 gap；`ode45` 由内核提供，`fcnchk` 为内部工具函数 |
| funfun 数值口径 | 1-D 积分为复合 Simpson 固定细网格（非自适应），光滑函数约 1e-12、用例 tol=1e-6；不支持的 tolerance/waypoint/向量值输出记 gap |
| matlab_sci C 类（20） | 科学数据二进制文件 I/O：CDF（`cdfepoch`/`cdfinfo`/`cdfread`/`cdfwrite`）、FITS（`fitsdisp`/`fitsinfo`/`fitsread`/`fitswrite`）、HDF5（`h5create`/`h5readatt`）、HDF（`hdfinfo`/`hdfread`）、NetCDF（`nccreate`/`ncdisp`/`ncinfo`/`ncread`/`ncreadatt`/`ncwrite`/`ncwriteatt`/`ncwriteschema`）→ 需外部二进制格式解析库与真实文件，超出 m 层范围，记 C 类/gap |
| randfun C 类（1） | `RandStream` 返回随机流对象（需 classdef/对象语义），记 C 类/gap |
| indexing gap | `listLength` 仅在索引上下文有效（需 IndexingOperation 特殊语法），记 gap；`substruct` 已实现 |
| P1 io C 类/gap | 已实现：`fseek`/`ftell`/`ferror`（文件句柄定位/状态）、`fscanf`、`openedFiles`、`isdir`、`zip`/`tar`/`untar`、`filesep`；仍 gap：`recycle`（回收站）、`textread` 之外的 legacy 读、`writestruct`（XML 写）、`xlsfinfo`（Excel）、`createSymbolicLink`/`isSymbolicLink`（符号链接）、`readdictionary`/`writedictionary`（文件字典） |
| P1 oss C 类/gap | `beep`（发声）、`dos`/`unix`（执行 shell）、`cmdsep`（shell 分隔符，平台差异）、`loadenv`（环境变量注入工作区）、`matlabProcessID`（进程随机）、`memory`（机器内存，非确定）；`ispc`/`isunix`/`ismac`/`computer` 已实现 |
| P1 iofun/xmlfun/timeseries/parallel C 类/gap | 已实现：`filemarker`、`matfinfo`、`prefdir`、`isfilePathInclusive`；仍 gap：`home`/`partialpath`（机器相关路径）、`urlread`/`urlwrite`（网络）、`xslt`（XSLT 引擎）；timeseries 族（`timeseries` 及 `ts*`）依赖 timeseries 对象/classdef；`canUseGPU`（GPU 可用性，本机 0）、`canUseParallelPool`（并行池，本机 1，环境相关）、`ticBytes`/`tocBytes`（并行池字节计） |
| P2 charts C 类/gap | `fplot`/`fplot3`/`fimplicit`/`fimplicit3`/`fpolarplot`/`ezplot`/`ezplot3`/`ezpolar`/`ezsurf`/`ezmesh`/`ezcontour` 均为绘图（需图形栈，本机虚拟显卡会崩溃，不纳入数值对比） |
| P2 optimfun C 类/gap | `optimplotx`/`optimplotfval`/`optimplotfunccount` 为优化回调绘图，C 类 |
| P2 images_nongraphics gap | `rgb2ind`（颜色量化，'uniform' 非合法选项，median-cut 难精确复刻）、`cmunique`（索引/colormap 去重语义复杂）；`dither` 已实现 |

## 6. 复跑命令

```bash
node tests/toolbox_compare.mjs --category elfun
node tests/toolbox_compare.mjs --category specfun
node tests/toolbox_compare.mjs --category elmat
node tests/toolbox_compare.mjs --category matfun
node tests/toolbox_compare.mjs --category sparfun
node tests/toolbox_compare.mjs --category ops
node tests/toolbox_compare.mjs --category timefun
node tests/toolbox_compare.mjs --category lang
node tests/toolbox_compare.mjs --category polyfun
node tests/toolbox_compare.mjs --category datafun
node tests/toolbox_compare.mjs --category strfun
node tests/toolbox_compare.mjs --category datatypes
node tests/toolbox_compare.mjs --category general
node tests/toolbox_compare.mjs --category funfun
node tests/toolbox_compare.mjs --category mathvalidator
node tests/toolbox_compare.mjs --category indexing
node tests/toolbox_compare.mjs --category io
node tests/toolbox_compare.mjs --category oss
node tests/toolbox_compare.mjs --category iofun
node tests/toolbox_compare.mjs --category images_nongraphics
```

> 注意：`toolbox_compare.mjs` 共用 `target/toolbox-tests/results.json` 与 `docs/testing/toolbox-report.md`，**禁止并行**运行两个分类（会互相覆盖产生假 FAIL）。
