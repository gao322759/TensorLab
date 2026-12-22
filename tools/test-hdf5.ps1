<#
.SYNOPSIS
    让 vendored RunMat 独立 workspace（PATCHES.md P14）复用根 target 里**已经编好**的 HDF5，
    从而不必在嵌套 workspace 里二次跑 CMake。

.DESCRIPTION
    背景（2026-12-22 实测，依赖源码逐行核对）：

    1) 根工作区怎么会编 HDF5：不是靠根 Cargo.toml，也不是 [patch]、不是 env，而是
       crates/tl-kernel/Cargo.toml:18
           hdf5-metno = { version = "0.13", features = ["static"] }
       这条 feature 让依赖链里唯一那份 hdf5-metno 打开 static → 走 hdf5-metno-src
       捆绑源码 + 本地 CMake，产物落在 <repo>\target\<profile>\build\hdf5-metno-src-*\out
       （内含 include\ 与 lib\，见 hdf5-metno-src 的 CMAKE_INSTALL_LIBDIR=lib）。

    2) 嵌套 workspace 为什么会炸：vendored 的
       third_party/runmat/runmat-runtime/Cargo.toml:408 只声明 hdf5-metno（**不带** static；
       只有 macOS 分支带 static+zlib），而嵌套 workspace 里没有 tl-kernel 去开 static，
       于是 hdf5-metno-sys 走「动态发现」分支，找不到 HDF5 就 panic：
           Unable to locate HDF5 root directory and/or headers.

    3) 为什么 HDF5_DIR 这条复用路线成立（不是投机）：
       * 那份 HDF5 是 BUILD_SHARED_LIBS=OFF 的**纯静态**构建，没有 hdf5.dll；
       * hdf5-metno-sys 的 validate_runtime_version() 显式兜底了静态安装：
             // If a static-only install there are no dylibs, in which case we skip the runtime checks
             let static_libs = &["libhdf5.a", "hdf5.lib", "libhdf5.lib"];
         → 找到静态库就沿用头文件里的版本，不再强求 DLL；
       * MSVC 下 build.rs 发的是 rustc-link-lib=dylib=hdf5，link.exe 实际找的就是
         hdf5.lib，静态归档同样能链上（还能省掉运行时找 DLL）。
       所以只要把 HDF5_DIR 指到 ...\out，既不用重编、也不需要 DLL、更不需要伪造任何东西。

    脚本行为：定位 → 校验（含 H5pubconf.h + hdf5.lib）→ 导出 HDF5_DIR → 在
    third_party\runmat 里跑 cargo test -p runmat-runtime --lib。找不到就列出候选路径并
    以 2 退出，绝不猜、不伪造。

.PARAMETER Profile
    根 target 的构建 profile，默认 debug（与 `cargo build -p tl-cli` 一致）。

.PARAMETER TestFilter
    给了就跑 `cargo test -p runmat-runtime --lib <filter>`（如 stats::random）；
    不给则只做编译自检 `--no-run`。

.PARAMETER Rebuild
    允许脚本代跑一次根构建把 HDF5 编出来（`cargo build -p tl-kernel`）。
    只有在根 target 里找不到可用 out 时才需要。

.PARAMETER CMakeGenerator
    仅在 -Rebuild 时生效并写入 $env:CMAKE_GENERATOR。默认 'Visual Studio 17 2022'
    （本机只装了 VS 17；CMake 自动选 'Visual Studio 18 2026' 正是
    docs/development.md 坑 2 记录的老问题；也可传 'Ninja'）。

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\test-hdf5.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\test-hdf5.ps1 -TestFilter stats::random

.OUTPUTS
    退出码：0 = cargo 成功；2 = 没找到可用 HDF5（已打印候选）；3 = 嵌套 workspace 缺失；
    其它 = cargo 原样返回的失败码。
#>

[CmdletBinding()]
param(
    [ValidateSet('debug', 'release')]
    [string]$Profile = 'debug',

    [string]$TestFilter = '',

    [switch]$Rebuild,

    [string]$CMakeGenerator = 'Visual Studio 17 2022'
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$Nested   = Join-Path (Join-Path $RepoRoot 'third_party') 'runmat'
$TargetRoot = Join-Path $RepoRoot 'target'

function Write-Step([string]$text) { Write-Host ""; Write-Host "== $text" -ForegroundColor Cyan }
function Write-Warn2([string]$text) { Write-Host "   $text" -ForegroundColor Yellow }

Write-Step "环境"
Write-Host "   repo root : $RepoRoot"
Write-Host "   nested ws : $Nested"
Write-Host "   target    : $TargetRoot ($Profile)"

if (-not (Test-Path (Join-Path $Nested 'Cargo.toml'))) {
    Write-Host ""
    Write-Host "FAIL: 找不到 $Nested\Cargo.toml —— 嵌套 workspace 未落地（见 PATCHES.md P14 / rmws-workspace.patch）" -ForegroundColor Red
    exit 3
}

# ---------------------------------------------------------------------------
# 候选发现：hdf5-metno-src 的 OUT_DIR 就是安装前缀（include\ + lib\）
# ---------------------------------------------------------------------------
function Get-Hdf5Candidates([string]$profile) {
    # 逐段 Join-Path：Windows 下拼出 ...\debug\build\hdf5-metno-src-*\out，
    # 其它平台上也不会把反斜杠当普通文件名字符（脚本本身保持可跨平台自测）
    $pattern = Join-Path (Join-Path (Join-Path (Join-Path $TargetRoot $profile) 'build') 'hdf5-metno-src-*') 'out'
    $found = @()
    foreach ($dir in (Get-ChildItem -Path $pattern -Directory -ErrorAction SilentlyContinue)) {
        $inc = Join-Path $dir.FullName 'include'
        $lib = Join-Path $dir.FullName 'lib'
        $bin = Join-Path $dir.FullName 'bin'

        $hasHeader = (Test-Path (Join-Path $inc 'H5pubconf.h')) -or (Test-Path (Join-Path $inc 'H5pubconf-64.h'))

        $libName = ''
        foreach ($name in @('hdf5.lib', 'libhdf5.lib', 'libhdf5.a')) {
            if (Test-Path (Join-Path $lib $name)) { $libName = $name; break }
        }

        $dllCount = 0
        if (Test-Path $bin) {
            $dllCount = @(Get-ChildItem -Path $bin -Filter '*.dll' -File -ErrorAction SilentlyContinue).Count
        }

        $found += [pscustomobject]@{
            Path      = $dir.FullName
            HasHeader = $hasHeader
            LibName   = $libName
            DllCount  = $dllCount
            Updated   = $dir.LastWriteTime
            Usable    = ($hasHeader -and ($libName -ne ''))
        }
    }
    return $found
}

function Show-Candidates($candidates) {
    if ($candidates.Count -eq 0) {
        Write-Warn2 "候选：无（$TargetRoot\$Profile\build\hdf5-metno-src-*\out 一个都没有）"
        return
    }
    Write-Host "   候选（共 $($candidates.Count) 个）："
    foreach ($c in $candidates) {
        $flag = if ($c.Usable) { 'OK  ' } else { 'BAD ' }
        $color = if ($c.Usable) { 'Green' } else { 'DarkYellow' }
        Write-Host ("   {0}{1}" -f $flag, $c.Path) -ForegroundColor $color
        Write-Host ("        H5pubconf.h={0}  lib={1}  dll={2}  updated={3}" -f $c.HasHeader, ($(if ($c.LibName) { $c.LibName } else { '<none>' })), $c.DllCount, $c.Updated)
    }
}

Write-Step "定位根 target 里的 HDF5"
$candidates = Get-Hdf5Candidates $Profile
$usable = @($candidates | Where-Object { $_.Usable })

if ($usable.Count -eq 0 -and $Rebuild) {
    Write-Warn2 "-Rebuild：根 target 里没有可用 HDF5，代跑一次根构建（只编 HDF5 那条依赖链）"
    Write-Host "   CMAKE_GENERATOR = $CMakeGenerator" -ForegroundColor Yellow
    $env:CMAKE_GENERATOR = $CMakeGenerator
    Push-Location $RepoRoot
    try {
        & cargo build -p tl-kernel
        $code = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($code -ne 0) {
        Write-Host ""
        Write-Host "FAIL: 根构建失败（exit=$code）。常见原因见 docs/development.md 坑 2：CMake 自动选了" -ForegroundColor Red
        Write-Host "      'Visual Studio 18 2026' 而本机只有 VS 17 —— 重跑并显式指定：" -ForegroundColor Red
        Write-Host "      -CMakeGenerator 'Visual Studio 17 2022'（或用 VS 自带 CMake，见坑 2）" -ForegroundColor Red
        exit $code
    }
    $candidates = Get-Hdf5Candidates $Profile
    $usable = @($candidates | Where-Object { $_.Usable })
}

Show-Candidates $candidates

if ($usable.Count -eq 0) {
    Write-Host ""
    Write-Host "FAIL: 没找到可用的 HDF5 安装前缀（需要 include\H5pubconf.h + lib\hdf5.lib）。" -ForegroundColor Red
    Write-Host "      不做任何猜测，直接退出 2。两条正规出路：" -ForegroundColor Red
    Write-Host "      a) 先在仓库根编一次（会把 HDF5 编到 target\$Profile）：cargo build -p tl-cli" -ForegroundColor Red
    Write-Host "         或 cargo build -p tl-kernel；然后重跑本脚本" -ForegroundColor Red
    Write-Host "      b) 让本脚本代跑：tools\test-hdf5.ps1 -Rebuild（会显式设 CMAKE_GENERATOR）" -ForegroundColor Red
    exit 2
}

# 多个可用 → 取最近更新的那个（并明确告知），避免默默选错
$chosen = $usable | Sort-Object -Property Updated -Descending | Select-Object -First 1
if ($usable.Count -gt 1) {
    Write-Warn2 "有 $($usable.Count) 个可用候选，取最近更新的那个：$($chosen.Path)"
}

Write-Step "复用已编好的 HDF5（不重编）"
$env:HDF5_DIR = $chosen.Path
Write-Host "   HDF5_DIR = $($chosen.Path)" -ForegroundColor Green
Write-Host "   include  = $(Join-Path $chosen.Path 'include')"
Write-Host "   lib      = $(Join-Path (Join-Path $chosen.Path 'lib') $chosen.LibName)"
if ($chosen.DllCount -eq 0) {
    Write-Host "   形态     = 纯静态（无 dll）→ hdf5-metno-sys 的 static-only 兜底生效，MSVC 直接链 hdf5.lib"
} else {
    Write-Warn2 "该前缀里还有 $($chosen.DllCount) 个 dll；hdf5-metno-sys 会优先走运行时版本校验"
}
Write-Host "   注意     : HDF5_DIR 只在本进程内生效，不污染当前 shell 会话"

Write-Step "cargo test（nested workspace）"
Push-Location $Nested
try {
    if ($TestFilter -ne '') {
        Write-Host "   cargo test -p runmat-runtime --lib $TestFilter" -ForegroundColor Cyan
        & cargo test -p runmat-runtime --lib $TestFilter
    } else {
        Write-Host "   cargo test -p runmat-runtime --lib --no-run" -ForegroundColor Cyan
        & cargo test -p runmat-runtime --lib --no-run
    }
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}

Write-Step "结果"
if ($code -eq 0) {
    Write-Host "   PASS（exit=0）" -ForegroundColor Green
    if ($TestFilter -eq '') {
        Write-Host "   只做了编译自检；要真跑 canary：tools\test-hdf5.ps1 -TestFilter stats::random"
    }
} else {
    Write-Host "   FAIL（exit=$code）—— 若仍停在 hdf5-metno-sys，请把完整 panic 贴回；" -ForegroundColor Red
    Write-Host "   若停在其它 crate，属另一问题（不是 HDF5 复用这条路）" -ForegroundColor Red
}
exit $code
