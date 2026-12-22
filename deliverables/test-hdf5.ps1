<#
.SYNOPSIS
    让 vendored RunMat 独立 workspace（PATCHES.md P14）编得过/跑得动 runmat-runtime 的
    lib 测试，并**优先复用根 target 里已经编好的 HDF5**，不重复跑 CMake。

.DESCRIPTION
    一、事实链（2026-12-22 逐行核对源码）

    1) 根侧的 HDF5 是谁开的：不是根 Cargo.toml，也不是 [patch]、不是 env，而是
       crates/tl-kernel/Cargo.toml:18
           hdf5-metno = { version = "0.13", features = ["static"] }
       这条 feature 经 cargo 的并集规则作用到依赖链里唯一那份 hdf5-metno ⇒
       hdf5-metno-src 绑源码 + 本地 CMake，产物落在
       <repo>\target\<profile>\build\hdf5-metno-src-*\out（include\ + lib\，无 bin\，无 dll）。

    2) vendored 的 third_party/runmat/runmat-runtime/Cargo.toml:408 只声明 hdf5-metno
       （不带 static；只有 macOS 分支带 static+zlib），而嵌套 workspace 里没有 tl-kernel
       ⇒ hdf5-metno-sys 走「动态发现」分支。

    3) 为什么 HDF5_DIR 这条路在 Windows 上**走不通**（上一版脚本踩的坑，已由源码证实）：
         hdf5-metno-sys-0.12.8/build.rs:576 validate_env_path()
             let bin_dir = inc_dir.parent().unwrap().join("bin").canonicalize().unwrap();  // ← 580 行
         * 静态安装没有 <out>\bin ⇒ canonicalize 直接 Err(NotFound) ⇒ 580 行 panic（就是你看到的那条）；
         * 就算手工建个空 bin\，紧接着还会 panic "{bin_dir} not found in PATH."（要求 <out>\bin 在 PATH 里）；
         * 而静态安装也没有 hdf5.dll。
       ⇒ 「设 HDF5_DIR 指向静态 out」= 结构性不可行，本脚本不再把它当主路径，只保留诊断。

    二、现在的做法（等价于让嵌套 workspace 与根同口径）

    * 在嵌套 workspace 里加一个**基础设施成员** third_party/runmat/_tl-hdf5-static，
      它只做一件事：hdf5-metno = { features = ["static"] }（等价 tl-kernel:18 那一行，
      不改 vendored 业务代码、不改其 manifest）。
    * 于是 hdf5-metno-sys 走「源码构建」分支：不再做 HDF5_DIR / PATH / DLL 校验。
    * 想要「不重编」就有两条杠杆（默认都开）：
        - CARGO_TARGET_DIR 指向根 target ⇒ 复用根里已编好的 hdf5-metno-src 产物；
        - 用根 Cargo.lock 覆盖嵌套 Cargo.lock ⇒ 版本对齐，fingerprint 才可能命中。
      若 fingerprint 没命中（cargo 真去跑 CMake），脚本已把 CMAKE_GENERATOR 设好
      （默认 'Visual Studio 17 2022'；CMake 自动选 'Visual Studio 18 2026' 是
      docs/development.md 坑 2 记过的老问题）。
    * 注意 cargo 的 feature 只在**同一次构建**里取并集：只选 -p runmat-runtime 时
      _tl-hdf5-static 不在该次构建，static 不生效；所以脚本实际执行的是
          cargo test -p runmat-runtime -p _tl-hdf5-static --lib --no-run
      （后者是空 lib，代价可忽略；`cargo tree -p runmat-runtime -p _tl-hdf5-static -e features`
      能看到 `hdf5-metno feature "static"`，只选前者则看不到）。

.PARAMETER TestFilter
    给了就跑 `cargo test -p runmat-runtime --lib <filter>`（如 stats::random）；不给则 --no-run。

.PARAMETER ReuseOnly
    只做六个候选的诊断（按 build.rs:576-590 的真实判据），不做 static 构建。
    任何候选都过不了 580 行时以 2 退出。

.PARAMETER IsolatedTarget
    不复用根 target，改用 third_party\runmat\target（会真跑 CMake 重编 HDF5）。

.PARAMETER NoLockSeed
    不把根 Cargo.lock 复制到嵌套 workspace（默认复制，为了版本与根已编产物对齐）。

.PARAMETER CMakeGenerator
    写进 $env:CMAKE_GENERATOR，默认 'Visual Studio 17 2022'（也可传 'Ninja'）。

.PARAMETER CMakeBin
    可选：VS 自带 CMake 的 bin 目录（坑 2 推荐用它），会前置到 PATH。

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\test-hdf5.ps1
    powershell -ExecutionPolicy Bypass -File tools\test-hdf5.ps1 -TestFilter stats::random
    powershell -ExecutionPolicy Bypass -File tools\test-hdf5.ps1 -ReuseOnly        # 只看候选诊断
    powershell -ExecutionPolicy Bypass -File tools\test-hdf5.ps1 -IsolatedTarget   # 强制重编

.OUTPUTS
    0 = cargo 成功；2 = 只要求复用候选但无一能过 580 行；3 = 嵌套 workspace 或其基础设施成员缺失；
    其它 = cargo 原样返回码。
#>

[CmdletBinding()]
param(
    [ValidateSet('debug', 'release')]
    [string]$Profile = 'debug',

    [string]$TestFilter = '',

    [switch]$ReuseOnly,

    [switch]$IsolatedTarget,

    [switch]$NoLockSeed,

    [string]$CMakeGenerator = 'Visual Studio 17 2022',

    [string]$CMakeBin = ''
)

$ErrorActionPreference = 'Stop'

$RepoRoot   = Split-Path -Parent $PSScriptRoot
$Nested     = Join-Path (Join-Path $RepoRoot 'third_party') 'runmat'
$TargetRoot = Join-Path $RepoRoot 'target'

function Write-Step([string]$text) { Write-Host ""; Write-Host "== $text" -ForegroundColor Cyan }
function Write-Note([string]$text) { Write-Host "   $text" }
function Write-Bad([string]$text)  { Write-Host "   $text" -ForegroundColor Red }
function Write-Warn2([string]$text){ Write-Host "   $text" -ForegroundColor Yellow }
function Write-Ok2([string]$text)  { Write-Host "   $text" -ForegroundColor Green }

function Normalize-Path([string]$p) {
    if ([string]::IsNullOrWhiteSpace($p)) { return '' }
    try {
        $full = [System.IO.Path]::GetFullPath($p)
        return $full.TrimEnd('\', '/')
    } catch { return '' }
}

function Get-PathEntries() {
    $result = @()
    foreach ($entry in ($env:PATH -split [System.IO.Path]::PathSeparator)) {
        $n = Normalize-Path $entry
        if ($n -ne '') { $result += $n }
    }
    return $result
}

# ---------------------------------------------------------------------------
# 0) 前置检查
# ---------------------------------------------------------------------------
Write-Step "环境"
Write-Note "repo root : $RepoRoot"
Write-Note "nested ws : $Nested"
Write-Note "target    : $TargetRoot ($Profile)"

if (-not (Test-Path (Join-Path $Nested 'Cargo.toml'))) {
    Write-Bad "FAIL: 找不到 $Nested\Cargo.toml —— 嵌套 workspace 未落地（先应用 rmws-workspace.patch / P14）"
    exit 3
}

$ForcerManifest = Join-Path (Join-Path $Nested '_tl-hdf5-static') 'Cargo.toml'
$HasForcer = Test-Path $ForcerManifest
if (-not $HasForcer) {
    Write-Bad "FAIL: 缺少基础设施成员 _tl-hdf5-static（用于把 hdf5-metno 的 static 打开）"
    Write-Bad "      它由 deliverables\hdf5-reuse.patch 引入；没有它，hdf5-metno-sys 只会走动态发现"
    exit 3
}
Write-Ok2 "static 开关：third_party\runmat\_tl-hdf5-static（hdf5-metno features = [""static""]）"

# ---------------------------------------------------------------------------
# 1) 六个候选逐个按 build.rs 真实判据诊断
#    判据（hdf5-metno-sys-0.12.8）：
#      * Header::parse / get_conf_header  → include\H5pubconf.h 或 include\H5pubconf-64.h
#      * finalize()                       → <root>\lib 与 <root>\bin 作为 link search
#      * validate_env_path (576-590)      → <root>\bin **必须存在** 且 **必须在 PATH 里**
#      * validate_runtime_version         → 无 dll 时回落到 lib\*.lib（静态兜底）
#    结论：静态安装（无 bin\）永远过不了 validate_env_path。
# ---------------------------------------------------------------------------
function Get-Hdf5Candidates([string]$profile) {
    $pattern = Join-Path (Join-Path (Join-Path (Join-Path $TargetRoot $profile) 'build') 'hdf5-metno-src-*') 'out'
    $pathEntries = Get-PathEntries
    $found = @()
    foreach ($dir in (Get-ChildItem -Path $pattern -Directory -ErrorAction SilentlyContinue)) {
        $inc = Join-Path $dir.FullName 'include'
        $lib = Join-Path $dir.FullName 'lib'
        $bin = Join-Path $dir.FullName 'bin'

        $headerName = ''
        foreach ($name in @('H5pubconf.h', 'H5pubconf-64.h')) {
            if (Test-Path (Join-Path $inc $name)) { $headerName = $name; break }
        }

        $libName = ''
        foreach ($name in @('hdf5.lib', 'libhdf5.lib', 'libhdf5.a')) {
            if (Test-Path (Join-Path $lib $name)) { $libName = $name; break }
        }

        $binExists = Test-Path $bin
        $binOnPath = $false
        if ($binExists) {
            $binNorm = Normalize-Path $bin
            foreach ($entry in $pathEntries) {
                if ($entry -eq $binNorm) { $binOnPath = $true; break }
            }
        }

        $hasDll = $false
        if ($binExists) {
            $dll = @(Get-ChildItem -Path $bin -Filter '*.dll' -File -ErrorAction SilentlyContinue).Count
            $hasDll = ($dll -gt 0)
        }

        $found += [pscustomobject]@{
            Path       = $dir.FullName
            Hash       = $dir.Parent.Name
            HeaderName = $headerName
            LibName    = $libName
            BinExists  = $binExists
            BinOnPath  = $binOnPath
            HasDll     = $hasDll
            Pass580    = ($headerName -ne '' -and $binExists -and $binOnPath)
            Updated    = $dir.LastWriteTime
        }
    }
    return $found
}

Write-Step "候选诊断（判据 = hdf5-metno-sys-0.12.8 build.rs:576-590 + get_conf_header）"
$candidates = Get-Hdf5Candidates $Profile
if ($candidates.Count -eq 0) {
    Write-Warn2 "候选：无（$TargetRoot\$Profile\build\hdf5-metno-src-*\out 不存在）"
} else {
    Write-Note "共 $($candidates.Count) 个候选："
    foreach ($c in ($candidates | Sort-Object -Property Updated -Descending)) {
        $headerTxt = if ($c.HeaderName) { $c.HeaderName } else { '<缺>' }
        $libTxt    = if ($c.LibName)    { $c.LibName }    else { '<缺>' }
        $binTxt    = if ($c.BinExists)  { '有' }          else { '<缺>（580 行必 panic）' }
        $pathTxt   = if ($c.BinOnPath)  { '在 PATH' }     else { '不在 PATH' }
        $dllTxt    = if ($c.HasDll)     { '有' }          else { '无（静态安装，正常）' }

        $color = if ($c.Pass580) { 'Green' } else { 'DarkYellow' }
        Write-Host ("   - {0}" -f $c.Hash) -ForegroundColor $color
        Write-Note ("        include\{0} | lib\{1} | bin\={2} | bin {3} | dll={4} | 过 580={5}" -f `
                    $headerTxt, $libTxt, $binTxt, $pathTxt, $dllTxt, $c.Pass580)
    }
}

$pass580 = @($candidates | Where-Object { $_.Pass580 })
Write-Note ""
if ($pass580.Count -eq 0) {
    Write-Warn2 "结论：0 个候选能过 build.rs:580 —— 静态 HDF5 安装没有 bin\（也不在 PATH），"
    Write-Warn2 "      HDF5_DIR 这条路在 Windows 上结构性不可行（源码判据，不是猜测）。"
} else {
    Write-Ok2 "结论：$($pass580.Count) 个候选能过 580（bin\ 存在且在 PATH）"
}

# 万一存在能过 580 的候选（例如你另装了带 bin 的 HDF5），仍然优先用它
$chosen = $null
if ($pass580.Count -gt 0) {
    $chosen = $pass580 | Sort-Object -Property Updated -Descending | Select-Object -First 1
}

if ($chosen -ne $null) {
    Write-Step "路径 A：复用候选（能过 580）"
    $env:HDF5_DIR = $chosen.Path
    Write-Ok2 "HDF5_DIR = $($chosen.Path)"
} else {
    Write-Step "路径 B：static 源码构建（与根 tl-kernel 同口径）"
    if ($ReuseOnly) {
        Write-Bad "FAIL: -ReuseOnly 且没有候选能过 580；去掉该开关即可走 static 构建"
        exit 2
    }
    Write-Note "机制：_tl-hdf5-static 把 hdf5-metno 的 static 打开 ⇒ hdf5-metno-sys 走源码分支，"
    Write-Note "      不再检查 HDF5_DIR / PATH / DLL（那三项正是 580 行 panic 的来源）"
    Write-Note "CMAKE_GENERATOR = $CMakeGenerator（仅当 cargo 真去跑 CMake 时生效）"
    $env:CMAKE_GENERATOR = $CMakeGenerator
    if ($CMakeBin -ne '') {
        if (-not (Test-Path $CMakeBin)) {
            Write-Bad "FAIL: -CMakeBin 指向的目录不存在：$CMakeBin"
            exit 3
        }
        $env:PATH = $CMakeBin + [System.IO.Path]::PathSeparator + $env:PATH
        Write-Note "已前置 CMake 到 PATH：$CMakeBin"
    }

    # 版本对齐：让嵌套 workspace 用根 Cargo.lock 里已编过的那批版本，
    # 这样 CARGO_TARGET_DIR 指到根 target 时 fingerprint 才可能命中（= 不重编 HDF5）
    if (-not $NoLockSeed) {
        $rootLock = Join-Path $RepoRoot 'Cargo.lock'
        $nestedLock = Join-Path $Nested 'Cargo.lock'
        if (Test-Path $rootLock) {
            Copy-Item -Path $rootLock -Destination $nestedLock -Force
            Write-Note "已用根 Cargo.lock 覆盖嵌套 Cargo.lock（版本对齐；该文件已 gitignore）"
        } else {
            Write-Warn2 "根 Cargo.lock 不存在，跳过版本对齐（cargo 会自行解析，可能重编 HDF5）"
        }
    }

    if ($IsolatedTarget) {
        Write-Note "target：使用嵌套 workspace 自己的 target（-IsolatedTarget，必然重编 HDF5）"
    } else {
        $env:CARGO_TARGET_DIR = $TargetRoot
        Write-Note "target：CARGO_TARGET_DIR = $TargetRoot（复用根已编产物，命中就不跑 CMake）"
    }
}

# ---------------------------------------------------------------------------
# 2) 跑 cargo
# ---------------------------------------------------------------------------
Write-Step "cargo test（nested workspace）"
# 关键：cargo 的 feature 只在**同一次构建的 unit graph 内**取并集。
# 只选 `-p runmat-runtime` 时，_tl-hdf5-static 不在这次构建里，它的 static 不会生效；
# 必须把它一起选进来（它是个空 lib，代价可忽略），static 才会作用到那份 hdf5-metno 上。
$cargoArgs = @('test', '-p', 'runmat-runtime')
if ($null -eq $chosen) { $cargoArgs += @('-p', '_tl-hdf5-static') }
$cargoArgs += '--lib'
if ($TestFilter -ne '') { $cargoArgs += $TestFilter } else { $cargoArgs += '--no-run' }

Push-Location $Nested
try {
    Write-Note ("cargo " + ($cargoArgs -join ' '))
    & cargo @cargoArgs
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}

Write-Step "结果"
if ($code -eq 0) {
    Write-Ok2 "PASS（exit=0）"
    if ($TestFilter -eq '') {
        Write-Note "只做了编译自检；要真跑 canary：tools\test-hdf5.ps1 -TestFilter stats::random"
    }
} else {
    Write-Bad "FAIL（exit=$code）"
    Write-Bad "若日志里出现 hdf5-metno-src / CMake 编译，说明 fingerprint 没命中、正在真编 HDF5："
    Write-Bad "  · 'Visual Studio 18 2026' 之类生成器错误 → 见 docs/development.md 坑 2"
    Write-Bad "  · 用 VS 自带 CMake：-CMakeBin '<VS>\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin'"
    Write-Bad "  · 或换 Ninja：-CMakeGenerator Ninja"
    Write-Bad "若仍停在 hdf5-metno-sys 的 panic，请把完整日志贴回（含 panic 行号）"
}
exit $code
