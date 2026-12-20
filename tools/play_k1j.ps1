# Launch the fist comparison in an isolated sparring lane.
param([switch]$Legacy)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$runner = Join-Path $env:TEMP 'cfo10w30\run-case.ps1'
$drive = if ($Legacy) { '--legacy-fists' } else { '--k1j' }
$caseId = "k1j-play-$([guid]::NewGuid().ToString('N'))"
$previousAppData = $env:APPDATA
$previousQaData = $env:CHRIST_FALLOW_QA_APPDATA
try {
    & $runner -Id $caseId -Project $project -QuitFrames 60000 -Realtime -TimeoutSec 2400 `
        -Script res://scripts/tools/verify_physical_combat.gd -CaseArgs @('--play', $drive)
} finally {
    $env:APPDATA = $previousAppData
    $env:CHRIST_FALLOW_QA_APPDATA = $previousQaData
}
