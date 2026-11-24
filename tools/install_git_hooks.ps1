<#
.SYNOPSIS
  Installs the repository's Git hooks (currently the binary budget pre-commit hook).

.DESCRIPTION
  Copies tools/git-hooks/pre-commit into the shared hooks folder of the main repository, so it
  applies to every worktree. An existing pre-commit hook with different content is left alone
  unless -Force is given. Run from the repository root:

    .\tools\install_git_hooks.ps1
#>
param([switch]$Force)

$ErrorActionPreference = "Stop"
$common = (git rev-parse --path-format=absolute --git-common-dir).Trim()
$hooksPath = (git config --get core.hooksPath)
if ($hooksPath) {
	throw "core.hooksPath is set to '$hooksPath'. Install the hook there by hand."
}
$source = Join-Path $PSScriptRoot "git-hooks\pre-commit"
$target = Join-Path $common "hooks\pre-commit"
$body = [IO.File]::ReadAllText($source).Replace("`r`n", "`n")
if ((Test-Path $target) -and -not $Force) {
	$current = [IO.File]::ReadAllText($target).Replace("`r`n", "`n")
	if ($current -ne $body) {
		throw "A different pre-commit hook already exists at $target. Use -Force to replace it."
	}
}
New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
[IO.File]::WriteAllText($target, $body, (New-Object System.Text.UTF8Encoding($false)))
Write-Output "Installed $target"
