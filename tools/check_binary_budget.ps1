<#
.SYNOPSIS
  Checks the repository binary size budget (overhaul O0 step 6, docs/OVERHAUL_PLAN.md).

.DESCRIPTION
  Christ Fallow keeps binaries in plain Git under a size budget instead of Git LFS. This script
  enforces the budget:

    - No file may exceed 25 MB. Files over 5 MB are reported.
    - New music and ambience under assets/audio/music or assets/audio/ambience must be OGG, not
      WAV. The four music WAVs committed before the policy are allowed.
    - Any other WAV (sound effects) may be at most 2 MB.
    - Heightmap tiles under assets/terrain may be at most 1.5 MB each, so a terrain edit only
      re-commits the tiles it changes.
    - The current assets/ tree may total at most 300 MB (temporary overhaul headroom; trim back to 200 MB for the first functional V1 release).
    - The packed size of all history should stay under 500 MB. Past that, the owner switches to
      Git LFS. The script reports this as a warning, not a failure.
    - With -Staged, GLBs that still store float weights or 0-1 UVs are noted, with the quantizer
      command (docs/design/ASSET_SPACE_REDUCTION.md, Step 1). This is a note, not a failure.

  With -Staged it checks the files added or modified in the index, for a pre-commit hook or a
  batch review. Otherwise it checks the tree at -Ref (default HEAD) and reports history size.
  The exit code is 1 when a rule fails and 0 otherwise.

.EXAMPLE
  .\tools\check_binary_budget.ps1
.EXAMPLE
  .\tools\check_binary_budget.ps1 -Staged
#>
param(
	[string]$Ref = "HEAD",
	[switch]$Staged
)

$ErrorActionPreference = "Stop"
$MB = 1048576
$FileLimit = 25 * $MB
$FileReport = 5 * $MB
$SfxWavLimit = 2 * $MB
$TileLimit = [int](1.5 * $MB)
# Temporary 300 MB overhaul cap; intended to trim assets/ back down to <= 200 MB before the first functional V1 release.
$AssetsLimit = 300 * $MB
$HistoryLimit = 500 * $MB
$LegacyMusicWav = @(
	"assets/audio/music/arena_chant_drums.wav",
	"assets/audio/music/tribal_combat_drums.wav",
	"assets/audio/music/valley_day_peace.wav",
	"assets/audio/music/valley_night_hearth.wav"
)

$failures = New-Object System.Collections.Generic.List[string]
$notes = New-Object System.Collections.Generic.List[string]

function Format-MB([double]$bytes) {
	return ("{0:N2} MB" -f ($bytes / $MB))
}

function Test-File([string]$path, [long]$size) {
	$lower = $path.ToLowerInvariant()
	if ($size -gt $FileLimit) {
		$failures.Add("$path is $(Format-MB $size), over the 25 MB file limit.")
	} elseif ($size -gt $FileReport) {
		$notes.Add("$path is $(Format-MB $size).")
	}
	if ($lower.EndsWith(".wav")) {
		$isLongForm = $lower.StartsWith("assets/audio/music/") -or $lower.StartsWith("assets/audio/ambience/")
		if ($isLongForm -and ($LegacyMusicWav -notcontains $path)) {
			$failures.Add("$path is a music or ambience WAV. Commit long-form audio as OGG.")
		} elseif (-not $isLongForm -and $size -gt $SfxWavLimit) {
			$failures.Add("$path is a $(Format-MB $size) WAV, over the 2 MB sound effect limit.")
		}
	}
	if ($lower.StartsWith("assets/terrain/") -and -not $lower.EndsWith(".import") -and $size -gt $TileLimit) {
		$failures.Add("$path is $(Format-MB $size), over the 1.5 MB heightmap tile limit.")
	}
}

$entries = @()
if ($Staged) {
	$names = @(git diff --cached --name-only --diff-filter=AMR)
	if ($LASTEXITCODE -ne 0) { throw "git diff --cached failed." }
	foreach ($name in $names) {
		if ([string]::IsNullOrWhiteSpace($name)) { continue }
		$sizeText = git cat-file -s ":$name"
		if ($LASTEXITCODE -ne 0) { continue }
		$entries += [pscustomobject]@{ Path = $name; Size = [long]$sizeText }
	}
	Write-Output ("Checking {0} staged file(s)." -f $entries.Count)
} else {
	$lines = @(git ls-tree -r -l $Ref)
	if ($LASTEXITCODE -ne 0) { throw "git ls-tree $Ref failed." }
	foreach ($line in $lines) {
		# <mode> <type> <object> <size>\t<path>
		$tab = $line.IndexOf("`t")
		$meta = $line.Substring(0, $tab) -split "\s+"
		if ($meta[1] -ne "blob") { continue }
		$entries += [pscustomobject]@{ Path = $line.Substring($tab + 1); Size = [long]$meta[3] }
	}
	Write-Output ("Checking {0} file(s) at {1}." -f $entries.Count, $Ref)
}

foreach ($entry in $entries) {
	Test-File $entry.Path $entry.Size
}

if ($Staged) {
	# Reads the working copy, which matches the index unless a staged GLB was changed again.
	$glbs = @($entries | Where-Object { $_.Path.ToLowerInvariant().EndsWith(".glb") -and (Test-Path -LiteralPath $_.Path) } | ForEach-Object { $_.Path })
	$python = Get-Command python -CommandType Application -ErrorAction SilentlyContinue
	if ($glbs.Count -gt 0 -and $null -ne $python) {
		$quantizer = Join-Path $PSScriptRoot "assets/space_reduction/quantize_glb.py"
		$float = @(& $python.Source -I $quantizer --list @glbs)
		foreach ($path in $float) {
			if (-not [string]::IsNullOrWhiteSpace($path)) {
				$notes.Add("$path still stores float weights or UVs. Run: python -I tools/assets/space_reduction/quantize_glb.py $path")
			}
		}
	}
}

if (-not $Staged) {
	$assets = ($entries | Where-Object { $_.Path.StartsWith("assets/") } | Measure-Object -Property Size -Sum).Sum
	if ($null -eq $assets) { $assets = 0 }
	Write-Output ("assets/ at {0}: {1} of the 300 MB overhaul budget (V1 trim target: 200 MB)." -f $Ref, (Format-MB $assets))
	if ($assets -gt $AssetsLimit) {
		$failures.Add("assets/ totals $(Format-MB $assets), over the 300 MB budget.")
	}
	# Packed size of every object reachable from any ref, independent of local repacking.
	# Needs Git 2.38 or later.
	$packedText = git rev-list --objects --all --disk-usage
	if ($LASTEXITCODE -ne 0) { throw "git rev-list --disk-usage failed. It needs Git 2.38 or later." }
	$packed = [long]$packedText
	Write-Output ("History, all refs: {0} packed of the 500 MB LFS trigger." -f (Format-MB $packed))
	if ($packed -gt $HistoryLimit) {
		$notes.Add("History is over 500 MB. The policy calls for the owner to move to Git LFS.")
	}
}

foreach ($n in $notes) { Write-Output "NOTE: $n" }
foreach ($f in $failures) { Write-Output "FAIL: $f" }
if ($failures.Count -gt 0) {
	Write-Output ("BINARY BUDGET FAILED ({0} problem(s))." -f $failures.Count)
	exit 1
}
Write-Output "BINARY BUDGET OK"
exit 0
