<#
.SYNOPSIS
  TensorLab 门禁启动器：注入 MSVC + Rust + Node 环境后调用 gates.ps1。

.DESCRIPTION
  本机条件：
    - MSVC: D:\Program Files\Microsoft Visual Studio\2026\Community\VC\Tools\MSVC\14.51.36231
    - Windows SDK: D:\Windows Kits\10 (10.0.26100.0)
    - Rust: C:\Users\admin\.cargo\bin
    - Node: C:\Users\admin\.workbuddy\binaries\node\versions\22.22.2-6
  用法：powershell -ExecutionPolicy Bypass -File tools\run-gates.ps1 -Stage all
#>
[CmdletBinding()]
param(
  [ValidateSet('deps','fmt','check','layers','test','compare','gui','all')]
  [string]$Stage = 'all',
  [int]$Jobs = 2,
  [switch]$ExcludeDesktop,
  [string]$Browser = '',
  [bool]$NoMatlab = $true
)

$ErrorActionPreference = 'Stop'

$msvc = 'D:\Program Files\Microsoft Visual Studio\2026\Community\VC\Tools\MSVC\14.51.36231'
$sdk  = 'D:\Windows Kits\10'
$ver  = '10.0.26100.0'
$cargo = 'C:\Users\admin\.cargo\bin'

# C: 盘已满（0 字节可用），rustc/cargo 的临时文件改落 F: 盘，避免
# "database or disk is full" / mmap rlib 失败（页面文件过小）导致编译产物损坏。
$tmp = Join-Path (Split-Path $PSScriptRoot -Parent) 'target\tmp'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$env:TEMP = $tmp
$env:TMP = $tmp

if (-not (Test-Path "$msvc\bin\Hostx64\x64\cl.exe")) { throw "MSVC cl.exe 未找到：$msvc" }
if (-not (Test-Path "$sdk\Include\$ver\um\windows.h")) { throw "Windows SDK $ver 未找到" }

$env:INCLUDE = @(
  "$msvc\include",
  "$sdk\Include\$ver\ucrt",
  "$sdk\Include\$ver\um",
  "$sdk\Include\$ver\shared",
  "$sdk\Include\$ver\winrt",
  "$sdk\Include\$ver\cppwinrt"
) -join ';'
$env:LIB = @("$msvc\lib\x64", "$sdk\Lib\$ver\ucrt\x64", "$sdk\Lib\$ver\um\x64") -join ';'
$env:LIBPATH = $env:LIB
$env:WindowsSdkDir = "$sdk\"
$env:WindowsSDKVersion = "$ver\"
$env:VCToolsInstallDir = "$msvc\"
$env:PATH = "$msvc\bin\Hostx64\x64;$cargo;" + $env:PATH

Write-Host "[run-gates] 环境已注入：MSVC 14.51 / SDK $ver / cargo 1.99" -ForegroundColor Cyan

$gate = Join-Path $PSScriptRoot 'gates.ps1'
$nl = if ($NoMatlab) { '$true' } else { '$false' }
$cmd = "& '$gate' -Stage '$Stage' -Jobs $Jobs -NoMatlab:$nl"
if ($ExcludeDesktop) { $cmd += ' -ExcludeDesktop' }
if ($Browser) { $cmd += " -Browser '$Browser'" }
& powershell -ExecutionPolicy Bypass -Command $cmd
exit $LASTEXITCODE
