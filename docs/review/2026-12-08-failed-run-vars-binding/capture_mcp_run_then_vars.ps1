# Drive tl-mcp-server over stdio (NDJSON JSON-RPC 2.0) and capture raw stdout/stderr bytes.
# Usage: -Exe <abs path> -Case <case-name-without-.m> -Tag <out tag> -McpOutDir <dir>
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$Case,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$McpOutDir,
    [string]$WorkDir = ''
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path $Exe)) { throw ('exe not found: ' + $Exe) }
$script = Join-Path $McpOutDir ($Case + '.m')
if (-not (Test-Path $script)) { throw ('case not found: ' + $script) }
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = (Resolve-Path (Join-Path $McpOutDir '..\..\..')).Path }

$jsonPath = $script.Replace('\', '\\')
$lines = @(
    '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"tl-evidence","version":"1.0"}}}',
    '{"jsonrpc":"2.0","id":2,"method":"tools/list"}',
    ('{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"run","arguments":{"path":"' + $jsonPath + '"}}}'),
    '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"vars","arguments":{}}}'
)

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $Exe
$psi.Arguments = ''
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = $WorkDir
$p = [System.Diagnostics.Process]::Start($psi)
$oMs = New-Object System.IO.MemoryStream
$eMs = New-Object System.IO.MemoryStream
$ot = $p.StandardOutput.BaseStream.CopyToAsync($oMs)
$et = $p.StandardError.BaseStream.CopyToAsync($eMs)
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$inBytes = New-Object System.IO.MemoryStream
foreach ($l in $lines) {
    $b = $utf8NoBom.GetBytes($l + "`n")
    $inBytes.Write($b, 0, $b.Length)
}
$raw = $inBytes.ToArray()
# Write raw UTF-8 bytes: ProcessStartInfo.StandardInput's default encoding in PS 5.1 is the
# console codepage, which made the server reject the stream ("did not contain valid UTF-8").
$p.StandardInput.BaseStream.Write($raw, 0, $raw.Length)
$p.StandardInput.BaseStream.Flush()
$p.StandardInput.Close()
[System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
$p.WaitForExit()

$ob = $oMs.ToArray()
$eb = $eMs.ToArray()
$obp = Join-Path $McpOutDir ('MCP_' + $Tag + '_' + $Case + '.stdout.bin')
$ebp = Join-Path $McpOutDir ('MCP_' + $Tag + '_' + $Case + '.stderr.bin')
[System.IO.File]::WriteAllBytes($obp, $ob)
[System.IO.File]::WriteAllBytes($ebp, $eb)

$hex = ''
$n = [math]::Min(64, $eb.Length)
for ($i = 0; $i -lt $n; $i++) { $hex += ('{0:X2}' -f $eb[$i]) }

('mcp_exe=' + $Exe)
('mcp_exe_sha256=' + (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash)
('case=' + $Case)
('exit=' + $p.ExitCode)
('stdout_bytes=' + $ob.Length)
('stdout_sha256=' + (Get-FileHash -LiteralPath $obp -Algorithm SHA256).Hash)
('stderr_bytes=' + $eb.Length)
('stderr_sha256=' + (Get-FileHash -LiteralPath $ebp -Algorithm SHA256).Hash)
('stderr_hex_head=' + $hex)
('--- stdout text (CR/LF marked) ---')
(([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r",'<CR>' -replace "`n",'<LF>')
('--- stderr text (CR/LF marked) ---')
(([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>')
