# Run from the project checkout on the Windows QA machine. Each comparison gets a fresh save directory.
param([switch]$Cave)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$runner = Join-Path $env:TEMP 'cfo10w30\run-case.ps1'
$site = if ($Cave) { 'hollow' } else { 'camp' }
$caseId = "k0-$site-$([guid]::NewGuid().ToString('N').Substring(0,8))"
$caseArgs = @('--play')
if ($Cave) { $caseArgs += '--cave' }
$previousAppData = $env:APPDATA
$previousQaData = $env:CHRIST_FALLOW_QA_APPDATA
try {
    & $runner -Id $caseId -Project $project -QuitFrames 60000 -Realtime -TimeoutSec 2400 `
        -Script res://scripts/tools/verify_held_melee.gd -CaseArgs $caseArgs
} finally {
    $env:APPDATA = $previousAppData
    $env:CHRIST_FALLOW_QA_APPDATA = $previousQaData
}
