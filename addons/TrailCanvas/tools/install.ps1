param([string]$AddOnsPath = 'D:/World of Warcraft/_forever_/Interface/AddOns')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
& node (Join-Path $PSScriptRoot 'build.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Runtime build failed' }
$source = Join-Path $projectRoot 'addon/TrailCanvas'
$parent = [IO.Path]::GetFullPath($AddOnsPath).TrimEnd([IO.Path]::DirectorySeparatorChar)
if (-not (Test-Path -LiteralPath $parent -PathType Container)) { throw 'AddOns directory does not exist' }
if ((Split-Path -Leaf $parent) -ne 'AddOns') { throw 'Expected an AddOns directory' }
$destination = [IO.Path]::GetFullPath((Join-Path $parent 'TrailCanvas'))
if ((Split-Path -Parent $destination) -ne $parent) { throw 'Destination escaped AddOns directory' }
if (Test-Path -LiteralPath $destination) {
    if ((Get-Item -LiteralPath $destination).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Refusing linked addon directory' }
    $backup = Join-Path $projectRoot ('backups/TrailCanvas-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Path (Split-Path -Parent $backup) -Force | Out-Null
    Copy-Item -LiteralPath $destination -Destination $backup -Recurse
    Write-Output "Backup: $backup"
}
New-Item -ItemType Directory -Path $destination -Force | Out-Null
Get-ChildItem -LiteralPath $source | Copy-Item -Destination $destination -Recurse -Force
$verified = 0
foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
    $relative = $file.FullName.Substring($source.Length).TrimStart('\','/')
    $installed = Join-Path $destination $relative
    if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $installed).Hash) { throw "Hash mismatch: $relative" }
    $verified++
}
Write-Output "Installed: $destination"
Write-Output "Verified files: $verified. SavedVariables were not modified. Client activation not verified."
