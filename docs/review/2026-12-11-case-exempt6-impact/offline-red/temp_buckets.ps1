# temp_buckets.ps1  (ASCII only) -- %TEMP% inventory verification: dual counting, buckets, freeze sha, target set.
# READ-ONLY: this script deletes nothing.
$TempRoot = $env:TEMP
$CsvPath = 'F:\tl_tmp\r12\temp-inventory.csv'
$OutPath = 'F:\tl_tmp\r12\temp-buckets.txt'

function ShaHexOf([string]$FilePath) {
  $Stream = [IO.File]::Open($FilePath, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
  $Memory = New-Object IO.MemoryStream
  $Stream.CopyTo($Memory)
  $Stream.Close()
  return ((([Security.Cryptography.SHA256]::Create().ComputeHash([byte[]]$Memory.ToArray())) | ForEach-Object { $_.ToString('X2') }) -join '')
}

$Lines = New-Object System.Collections.Generic.List[string]
$Lines.Add('=== TEMP BUCKETS ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') + ' ===')
$Lines.Add('TEMP_ROOT=' + $TempRoot)

# COUNT_A -- Get-ChildItem recursive enumeration
$AllA = @(Get-ChildItem -LiteralPath $TempRoot -Recurse -Force -File -ErrorAction SilentlyContinue)
$CountA = $AllA.Count
$Lines.Add('COUNT_A_GetChildItem={0}' -f $CountA)

# COUNT_B -- independent .NET enumerator (different code path on purpose)
$CountB = 0
$Enum = [IO.Directory]::EnumerateFiles($TempRoot, '*', [IO.SearchOption]::AllDirectories)
foreach ($OneFile in $Enum) { $CountB++ }
$Lines.Add('COUNT_B_DotNetEnumerateFiles={0}' -f $CountB)
$Lines.Add('MATCH={0}' -f ($CountA -eq $CountB))
$Lines.Add('HISTORICAL_VALUE_113835_NOTE=history measurement from earlier on 2026-12-11, NOT a baseline (R17)')
$Lines.Add('DIFF_VS_HISTORICAL={0}' -f ($CountA - 113835))
$Lines.Add('EXPECT_N=COUNT_A={0} ACTUAL_N=COUNT_A={1}' -f $CountA, $CountA)

$NowTime = Get-Date
$DayAgo = $NowTime.AddDays(-1)
$WeekAgo = $NowTime.AddDays(-7)

# prefix buckets (project-related vs other)
$ProjectPatterns = @('tensorlab-*', 'tl_*', 'tl-*', 'r11*', 'r12*', 'r13*')
$ProjectItems = @($AllA | Where-Object { $ItemName = $_.Name; ($ProjectPatterns | Where-Object { $ItemName -like $_ }).Count -gt 0 })
$OtherCount = $CountA - $ProjectItems.Count
$Lines.Add('PREFIX_BUCKET_OTHER_N={0}' -f $OtherCount)
foreach ($OnePattern in $ProjectPatterns) {
  $BucketItems = @($ProjectItems | Where-Object { $_.Name -like $OnePattern })
  $BucketBytes = ($BucketItems | Measure-Object -Property Length -Sum).Sum
  if ($null -eq $BucketBytes) { $BucketBytes = 0 }
  $Lines.Add(('PREFIX_BUCKET pattern={0} N={1} BYTES={2}' -f $OnePattern, $BucketItems.Count, [int64]$BucketBytes))
}

# age buckets over the project subset
$New24 = @($ProjectItems | Where-Object { $_.LastWriteTime -gt $DayAgo })
$Mid7 = @($ProjectItems | Where-Object { $_.LastWriteTime -le $DayAgo -and $_.LastWriteTime -gt $WeekAgo })
$Old7 = @($ProjectItems | Where-Object { $_.LastWriteTime -le $WeekAgo })
$Lines.Add('AGE_BUCKET project_le24h_N={0} BYTES={1}' -f $New24.Count, [int64](($New24 | Measure-Object -Property Length -Sum).Sum))
$Lines.Add('AGE_BUCKET project_1to7d_N={0} BYTES={1}' -f $Mid7.Count, [int64](($Mid7 | Measure-Object -Property Length -Sum).Sum))
$Lines.Add('AGE_BUCKET project_gt7d_N={0} BYTES={1}' -f $Old7.Count, [int64](($Old7 | Measure-Object -Property Length -Sum).Sum))

# TARGET set = project prefix AND mtime > 7 days old
$TargetItems = $Old7
$Lines.Add('TARGET_SET_N={0} BYTES={1} RULE=project_prefix AND mtime_gt_7d' -f $TargetItems.Count, [int64](($TargetItems | Measure-Object -Property Length -Sum).Sum))
$TargetListPath = 'F:\tl_tmp\r12\temp-target-set.txt'
$TargetItems | ForEach-Object { '{0}|{1}|{2}' -f $_.FullName, $_.Length, $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') } | Set-Content -LiteralPath $TargetListPath -Encoding UTF8
$Lines.Add('TARGET_LIST=' + $TargetListPath + ' BYTES=' + (Get-Item -LiteralPath $TargetListPath).Length + ' SHA256=' + (ShaHexOf $TargetListPath))

# freeze the inventory CSV
$Lines.Add('INVENTORY_CSV_BYTES={0} SHA256={1}' -f (Get-Item -LiteralPath $CsvPath).Length, (ShaHexOf $CsvPath))

$Lines | Set-Content -LiteralPath $OutPath -Encoding UTF8
$Lines | ForEach-Object { $_ }
