param(
    [Parameter(Mandatory)] [string]$Id,
    [Parameter(Mandatory)] [string]$Script,
    [int]$QuitFrames = 4000,
    [string[]]$CaseArgs = @(),
    [switch]$Realtime,
    [string[]]$GodotExtra = @(),
    [Parameter(Mandatory)] [string]$Project,
    [string]$QaRoot = (Join-Path $env:TEMP 'cfo10w30'),
    [int]$TimeoutSec = 900,
    # Diagnosis only: copy shader and pipeline caches from an earlier run folder.
    [string]$SeedCachesFrom = ''
)
# One Godot process at a time on this PC, guarded by %TEMP%\cf-vulkan-gpu.lock (shared with every agent).
$ErrorActionPreference = 'Stop'
$godot = $env:GODOT_EXE
if (-not $godot) { $godot = Join-Path $env:USERPROFILE 'Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe' }
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
$lock = Join-Path $env:TEMP 'cf-vulkan-gpu.lock'
$sessionLog = Join-Path $QaRoot 'results.log'
$run = Join-Path $QaRoot $Id
if (Test-Path -LiteralPath $run) { throw "Run folder $run already exists." }
$deadline = (Get-Date).AddMinutes(30)
while ($true) {
    if (-not (Get-Process -Name '*godot*' -ErrorAction SilentlyContinue)) {
        try {
            $s = [IO.File]::Open($lock, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            $w = [IO.StreamWriter]::new($s); $w.WriteLine("PID=$PID;owner=o10-w30;id=$Id"); $w.Dispose()
            break
        } catch [IO.IOException] { }
    }
    if ((Get-Date) -gt $deadline) { throw 'Timed out waiting for the GPU lock.' }
    Start-Sleep -Seconds 20
}
try {
    $capture = Join-Path $run 'cap'
    New-Item -ItemType Directory -Path $capture | Out-Null
    if ($SeedCachesFrom) {
        $srcUser = Join-Path $SeedCachesFrom 'Godot\app_userdata\Christ Fallow'
        $dstUser = Join-Path $run 'Godot\app_userdata\Christ Fallow'
        New-Item -ItemType Directory -Path $dstUser -Force | Out-Null
        foreach ($d in 'shader_cache', 'vulkan') { Copy-Item -LiteralPath (Join-Path $srcUser $d) -Destination $dstUser -Recurse }
    }
    $env:APPDATA = $run
    $env:CHRIST_FALLOW_QA_APPDATA = $run
    $launch = @('--path', $Project, '--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan', '--resolution', '1600x900', '--disable-vsync')
    if ($Realtime) { $launch += @('--max-fps', '0') } else { $launch += @('--fixed-fps', '60') }
    $launch += $GodotExtra
    $launch += @('--quit-after', [string]$QuitFrames, '--log-file', "$run\godot.log", '--script', $Script, '--', "--out-dir=$capture")
    if (Test-Path -LiteralPath (Join-Path $tiles 'height_0_0.r16')) {
        $launch += "--height-dir=$tiles"
    }
    $launch += $CaseArgs
    $quoted = ($launch | ForEach-Object { '"' + $_ + '"' }) -join ' '
    Set-Content -LiteralPath "$run\command.txt" -Encoding UTF8 -Value @("`$env:APPDATA = '$run'", "`$env:CHRIST_FALLOW_QA_APPDATA = '$run'", "& `"$godot`" $quoted", "commit=$(git -C $Project rev-parse --short HEAD) dirty=$((git -C $Project status --porcelain | Measure-Object).Count)")
    Add-Content -LiteralPath $sessionLog -Value "START $Id at $(Get-Date -Format 'HH:mm:ss')"
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $p = Start-Process -FilePath $godot -ArgumentList $quoted -NoNewWindow -PassThru -RedirectStandardOutput "$run\console.log" -RedirectStandardError "$run\stderr.log"
    $null = $p.Handle
    if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); $p.WaitForExit(); $code = 'timeout' } else { $code = $p.ExitCode }
    $sw.Stop()
    Set-Content -LiteralPath "$run\exit.txt" -Value $code
    Add-Content -LiteralPath $sessionLog -Value "EXIT $Id $code ($([Math]::Round($sw.Elapsed.TotalSeconds, 1)) s)"
    foreach ($line in (Select-String -LiteralPath "$run\console.log" -Pattern 'VERIFICATION PASSED|VERIFICATION FAILED|PASSED \(|^FAIL |^wall frame ms|^TRAVEL distance=|^TRAVEL HITCH|SCRIPT ERROR|Parse Error')) {
        Add-Content -LiteralPath $sessionLog -Value "$Id | $($line.Line)"
    }
    Write-Host "EXIT $Id $code"
} finally {
    Remove-Item -LiteralPath $lock -Force -ErrorAction SilentlyContinue
}
