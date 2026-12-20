# xchk_show.ps1 -- dump a .err.bin as bytes/hex/ANSI-decoded/UTF8-decoded (ASCII-only script).
foreach ($t in @('xchk_t3')) {
    $p = Join-Path $PSScriptRoot ($t + '.err.bin')
    if (-not (Test-Path $p)) { 'MISSING|' + $p; continue }
    $b = [IO.File]::ReadAllBytes($p)
    'ERRBYTES|' + $t + '|' + $b.Length
    $hex = ''
    foreach ($x in $b) { $hex = $hex + $x.ToString('x2') }
    'HEX|' + $hex
    'ANSI|' + [Text.Encoding]::Default.GetString($b)
    'UTF8|' + [Text.Encoding]::UTF8.GetString($b)
}
