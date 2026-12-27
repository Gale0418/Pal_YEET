$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$target = Join-Path $repo ('output\recovery-test-' + [guid]::NewGuid().ToString('N'))
$result = & (Join-Path $repo 'tools\stage-yeet-save-recovery.ps1') -OutputRoot $target | ConvertFrom-Json
if ($result.status -ne 'staged-not-runtime-verified') { throw '不得宣稱 runtime 通過。' }
$files = @(Get-ChildItem -LiteralPath $target -Recurse -File)
if ($files.Count -ne 1 -or $files[0].Name -ne 'yeet_terminal.jsonc') { throw '相容套件混入其他 payload。' }
$row = (Get-Content -LiteralPath $files[0].FullName -Raw -Encoding UTF8 | ConvertFrom-Json).YEET_Terminal
if ($row.Technology.UnlockBuildObjects[0] -ne 'YEET_Terminal') { throw '舊建築 ID 未保留。' }
$rejected = $false
try { & (Join-Path $repo 'tools\stage-yeet-save-recovery.ps1') -OutputRoot $target | Out-Null }
catch { $rejected = $true }
if (-not $rejected) { throw '必須拒絕覆蓋既有輸出。' }
Write-Output "PASS: recovery stage identity, payload and overwrite protection; output=$target"
