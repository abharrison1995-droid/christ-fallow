param([Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference='Stop'
$release='https://github.com/abharrison1995-droid/christ-fallow/releases/download/little-steve-wildlife-rollout-20261230/'
$rows=Import-Csv -LiteralPath (Join-Path $PSScriptRoot 'SHA256.csv')
if($rows.Count -ne 11){throw 'Unexpected handoff manifest count'}
New-Item -ItemType Directory -Path $Destination -Force | Out-Null
$root=(Resolve-Path -LiteralPath $Destination).Path
foreach($row in $rows){
    $path=[IO.Path]::GetFullPath((Join-Path $root $row.relative_path))
    if(-not $path.StartsWith($root.TrimEnd([IO.Path]::DirectorySeparatorChar)+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Invalid destination'}
    if(Test-Path -LiteralPath $path){
        if((Get-Item -LiteralPath $path).Length -eq [long]$row.bytes -and (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $row.sha256){Write-Host "Verified existing: $($row.relative_path)";continue}
        throw "A different file exists at $path. Choose a clean destination or move it manually."
    }
    New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force|Out-Null
    $temp=$path+'.part'
    if(Test-Path -LiteralPath $temp){throw "Partial file exists: $temp. Use a clean destination or inspect it first."}
    $url=$release+[Uri]::EscapeDataString((Split-Path -Leaf $path))
    Invoke-WebRequest -Uri $url -OutFile $temp -UseBasicParsing
    if((Get-Item -LiteralPath $temp).Length -ne [long]$row.bytes -or (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $row.sha256){throw "Size/hash mismatch: $temp"}
    Move-Item -LiteralPath $temp -Destination $path
    Write-Host "Verified: $($row.relative_path)"
}
Write-Host "All $($rows.Count) files verified in $root"
