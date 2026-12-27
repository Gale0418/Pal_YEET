[CmdletBinding()]
param([string]$OutputRoot)

# 舊存檔相容套件：保留建築 ID，使用原版工作台；不部署至遊戲。
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$source = Join-Path $repo 'PalSchema\mods\YEETTerminal\buildings\yeet_terminal.jsonc'
$text = Get-Content -LiteralPath $source -Raw -Encoding UTF8
$rows = $text | ConvertFrom-Json
$row = $rows.YEET_Terminal
$vanilla = '/Game/Pal/Blueprint/MapObject/BuildObject/BP_BuildObject_WorkBench.BP_BuildObject_WorkBench_C'
if ($rows.PSObject.Properties.Count -ne 1 -or $row.BlueprintClassSoft -ne $vanilla -or
    $row.BlueprintClassName -ne 'BP_BuildObject_WorkBench') {
    throw '相容資料列必須只有 YEET_Terminal，且使用原版 WorkBench 類別。'
}
if (-not $OutputRoot) {
    $OutputRoot = Join-Path $repo ('output\save-recovery-' + [guid]::NewGuid().ToString('N'))
}
$output = [IO.Path]::GetFullPath($OutputRoot)
if (Test-Path -LiteralPath $output) { throw '輸出路徑已存在；拒絕覆蓋。' }
$destination = Join-Path $output 'PalSchema\mods\YEETTerminal\buildings'
New-Item -ItemType Directory -Path $destination -Force | Out-Null
Copy-Item -LiteralPath $source -Destination $destination
$copied = Join-Path $destination 'yeet_terminal.jsonc'
if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $copied).Hash) {
    throw '相容資料列複製 hash 不符。'
}
[pscustomobject]@{
    status = 'staged-not-runtime-verified'
    output = $output
    buildingId = 'YEET_Terminal'
    blueprint = $vanilla
    prerequisites = @('Palworld 相容的 UE4SS', 'PalSchema')
    excluded = @('YEET.pak', 'YEETCaravanCore', 'YEETAnatomyProbe', 'YEETRuntimeProbe')
} | ConvertTo-Json -Depth 3
