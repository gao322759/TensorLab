# A10 抽验（最终 exe）单命令执行脚本
# 目的：把「查并发 -> 固化校验 -> 跑 21 例 -> 立刻快照」压成一条命令，避免"等下一轮"导致证据被覆盖。
# 用法（在仓库根执行）：
#   powershell -NoProfile -ExecutionPolicy Bypass -File docs/testing/scripts/a10_finalexe_check.ps1 -Exe target/artifacts/<k2done>.exe
#   powershell -NoProfile -ExecutionPolicy Bypass -File docs/testing/scripts/a10_finalexe_check.ps1 -Exe <path> -CheckOnly
param(
    [Parameter(Mandatory = $true)][string]$Exe,
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'

# 1) 并发检查：runner 共享 target/toolbox-tests/tl/*.m 与 docs/testing/toolbox-report.md，同一台机不得并行
$nodes = @(Get-CimInstance Win32_Process -Filter "Name='node.exe'" -ErrorAction SilentlyContinue)
if ($nodes.Count -gt 0) {
    Write-Host "!! 检测到 $($nodes.Count) 个 node.exe 进程，runner 不并发安全，请先确认无其他 runner："
    foreach ($n in $nodes) { Write-Host ("   pid={0} cmd={1}" -f $n.ProcessId, ($n.CommandLine -replace '\s+', ' ')) }
    if (-not $CheckOnly) {
        Write-Host "!! 已中止（未启动对拍）。确认无并发后重跑，或加 -CheckOnly 仅做检查。"
        exit 2
    }
} else {
    Write-Host "并发检查：无其他 node.exe 进程 OK"
}

# 2) 固化校验（artifact-freeze：每轮开跑前复核副本 sha 未变）
$f = Get-Item $Exe
$sha = (Get-FileHash $f.FullName -Algorithm SHA256).Hash
Write-Host "被测二进制: $($f.FullName)"
Write-Host "  大小 $($f.Length) B | mtime $($f.LastWriteTime) | sha256 $sha"
if ((Split-Path $f.DirectoryName -Leaf) -ne 'artifacts') {
    Write-Host "!! 警告：该文件不在 target/artifacts（固化副本目录）下，按 artifact-freeze 应先固化再跑。"
}
if ($CheckOnly) { Write-Host "仅检查模式，未执行对拍。"; exit 0 }

# 3) 跑 21 例（记录启动时刻，用于事后核对 results.json 是否被插写）
$start = Get-Date
Write-Host "runStart: $($start.ToString('yyyy-MM-dd HH:mm:ss.fff'))"
& node tests/toolbox_compare.mjs --only-fn normfit,ss2zp,tf2zp --tensorlab $f.FullName --timeout 60
$rc = $LASTEXITCODE
$end = Get-Date
Write-Host "runEnd  : $($end.ToString('yyyy-MM-dd HH:mm:ss.fff'))  退出码 $rc（1=有 FAIL，属预期：4 条极点顺序 FAIL 应保持 FAIL）"

# 3b) 共享写点核对：results.json / toolbox-report.md 的 mtime 必须落在本次 [start,end] 内，且跑前快照确认未提前变动
$rj = Get-Item 'target/toolbox-tests/results.json'
$rp = Get-Item 'docs/testing/toolbox-report.md'
Write-Host ("results.json   mtime={0:HH:mm:ss.fff}  {1} B" -f $rj.LastWriteTime, $rj.Length)
Write-Host ("toolbox-report mtime={0:HH:mm:ss.fff}  {1} B" -f $rp.LastWriteTime, $rp.Length)
$bad = @()
if ($rj.LastWriteTime -lt $start.AddSeconds(-1)) { $bad += 'results.json 早于本次启动(未被本轮写入或已被人写)' }
if ($rp.LastWriteTime -lt $start.AddSeconds(-1)) { $bad += 'toolbox-report.md 早于本次启动' }
if ($rj.LastWriteTime -gt $end.AddSeconds(5)) { $bad += 'results.json 晚于本次结束(疑似他人插写)' }
$tr = Get-ChildItem 'target/toolbox-tests/run-trace-*.jsonl' | Sort-Object LastWriteTime | Select-Object -Last 1
Write-Host ("最新 trace: {0} mtime={1:HH:mm:ss}" -f $tr.Name, $tr.LastWriteTime)
if ($tr.LastWriteTime -lt $start.AddSeconds(-2)) { Write-Host "!! 最新 trace 不属于本轮，注意并发可能" }
if ($bad.Count -gt 0) { Write-Host "!! 共享写点核对不通过："; $bad | ForEach-Object { Write-Host "   - $_" } } else { Write-Host "共享写点核对：results.json 与报告 mtime 均落在本轮窗口内 OK" }

# 4) 立刻快照（不等下一轮）
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$snap = "target/tmp-classify/w31/a10-finalexe-$stamp.md"
Copy-Item "docs/testing/toolbox-report.md" $snap -Force
$snapJ = "target/tmp-classify/w31/a10-finalexe-$stamp.results.json"
Copy-Item 'target/toolbox-tests/results.json' $snapJ -Force
$s = Get-Item $snap
Write-Host "报告快照: $snap ($($s.Length) B)"
Write-Host "结果快照: $snapJ ($((Get-Item $snapJ).Length) B)"
