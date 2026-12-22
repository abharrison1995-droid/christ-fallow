# Interactive tour with isolated application data. Run -Check for an unattended pass.
param([switch]$Check, [switch]$Faith, [switch]$CombatDebug)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$qa = Join-Path $env:TEMP 'cfo10w30'
$run = 'combat-tour-' + [guid]::NewGuid().ToString('N')
$folder = Join-Path $qa $run
$flags = @('--play','--k1j')
if ($Check) { $flags += '--tour-check' }
if ($Faith) { $flags += '--faith-enabled' }
if ($CombatDebug) { $flags += '--combat-debug' }
$oldData = $env:APPDATA
$oldQA = $env:CHRIST_FALLOW_QA_APPDATA
try {
    # Install the runner on a fresh workstation without replacing a local setup.
    $runner = Join-Path $qa 'run-case.ps1'
    if (!(Test-Path -LiteralPath $runner)) {
        New-Item -ItemType Directory -Path $qa -Force | Out-Null
        [IO.File]::Copy((Join-Path $PSScriptRoot 'run-case.ps1'), $runner, $false)
    }
    Write-Host "Starting Christ Fallow combat tour. Allow a minute to load." -ForegroundColor Yellow
    Write-Host 'Home opens notes and trials. PgUp / PgDn change trial. End resets.'
    Write-Host "Your notes: $project\scratch\combat-playtest\Combat-notes.txt"
    & "$qa\run-case.ps1" -Id $run -Project $project -QuitFrames 60000 -Realtime:(-not $Check) -TimeoutSec 3600 `
        -Script res://scripts/tools/combat_playtest.gd -CaseArgs $flags
    $lines = Get-Content -LiteralPath "$folder\console.log","$folder\stderr.log"
    $bad = @($lines -match 'FAIL |SCRIPT ERROR|Parse Error')
    $marker = if ($Check) { '^COMBAT TOUR VERIFICATION PASSED' } else { '^TOUR READY ' }
    if ((Get-Content -LiteralPath "$folder\exit.txt") -ne '0' -or $bad.Count -or !($lines -match $marker)) {
        $bad | Select-Object -First 5 | Write-Host
        throw "Combat tour did not close cleanly. Logs in $folder"
    }
    if ($Check) { $lines -match $marker }
} finally {
    $env:APPDATA = $oldData
    $env:CHRIST_FALLOW_QA_APPDATA = $oldQA
}
