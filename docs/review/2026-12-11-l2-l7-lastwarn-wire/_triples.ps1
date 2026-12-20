# ASCII-only. Emit bytes/LF/CR/sha256 for every file in this unit directory.
$unit = $PSScriptRoot
Get-ChildItem -Path $unit -File | Sort-Object Name | ForEach-Object {
    $b = [System.IO.File]::ReadAllBytes($_.FullName)
    $lf = 0
    $cr = 0
    foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    $sha = (Get-FileHash -Path $_.FullName -Algorithm SHA256).Hash
    '{0}|{1}|{2}|{3}|{4}' -f $_.Name, $b.Length, $lf, $cr, $sha
}
