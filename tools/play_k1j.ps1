# Launch a matched comparison in the isolated sparring lane.
param(
    [switch]$Legacy,
    [switch]$ThrustLane,
    [switch]$CombatDebug,
    [ValidateSet('','right','left')]
    [string]$SideView = '',
    [ValidateSet('UNARMED','CRUDE_SPEAR','STONE_SPEAR','ANIMAL_TOOTH_SPEAR','GREAT_SPEAR','DINO_TOOTH_SPEAR',
                 'CRUDE_CLUB','WOODEN_CLUB','STONE_CLUB','WAR_CLUB','BARBED_BONE_CLUB','GLOOM_CLUB',
                 'CRUDE_KNIFE','CRAFTED_FLINT_KNIFE','BONE_KNIFE','OBSIDIAN_KNIFE','FLINT_DIRK','DEEP_SHIV',
                 'CRUDE_CLEAVER','FLINT_CLEAVER','CRAFTED_FLINT_CLEAVER','BONE_CLEAVER','OBSIDIAN_CLEAVER')]
    [string]$Weapon = 'UNARMED'
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$runner = Join-Path $env:TEMP 'cfo10w30\run-case.ps1'
$drive = if ($Legacy) { '--legacy-fists' } else { '--k1j' }
$laneArgs = @('--play', $drive, "--k1j-weapon=$($Weapon.ToUpperInvariant())")
if ($ThrustLane) { $laneArgs += '--thrust-lane' }
if ($CombatDebug) {
    $laneArgs += '--combat-debug'
    if ($SideView) { $laneArgs += "--combat-debug-side=$SideView" }
}
$caseId = "k1j-play-$([guid]::NewGuid().ToString('N'))"
$previousAppData = $env:APPDATA
$previousQaData = $env:CHRIST_FALLOW_QA_APPDATA
try {
    & $runner -Id $caseId -Project $project -QuitFrames 60000 -Realtime -TimeoutSec 2400 `
        -Script res://scripts/tools/verify_physical_combat.gd -CaseArgs $laneArgs
} finally {
    $env:APPDATA = $previousAppData
    $env:CHRIST_FALLOW_QA_APPDATA = $previousQaData
}
