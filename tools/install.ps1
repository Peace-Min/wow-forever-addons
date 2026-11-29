param(
    [Parameter(Mandatory=$true)][ValidatePattern('^[A-Za-z][A-Za-z0-9]{2,49}$')][string]$Addon,
    [string]$AddOnsPath
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $AddOnsPath) {
    $configFile = if ($env:WOW_FOREVER_CONFIG) { $env:WOW_FOREVER_CONFIG } else { Join-Path $repoRoot 'config/local.json' }
    if (-not (Test-Path -LiteralPath $configFile)) { throw 'Copy config/local.example.json to config/local.json and configure addonsPath, or pass -AddOnsPath' }
    $AddOnsPath = (Get-Content -LiteralPath $configFile -Raw | ConvertFrom-Json).addonsPath
}
if (-not $AddOnsPath) { throw 'addonsPath is empty' }
$project = Join-Path $repoRoot "addons/$Addon"
$source = Join-Path $project "addon/$Addon"
if (-not (Test-Path -LiteralPath (Join-Path $source "$Addon.toc"))) { throw 'Unknown addon' }
$build = Join-Path $project 'tools/build.cjs'
if (Test-Path -LiteralPath $build) { & node $build; if ($LASTEXITCODE -ne 0) { throw 'Build failed' } }
$parent = [IO.Path]::GetFullPath($AddOnsPath).TrimEnd([IO.Path]::DirectorySeparatorChar)
if ((Split-Path -Leaf $parent) -ne 'AddOns' -or -not (Test-Path -LiteralPath $parent -PathType Container)) { throw 'Expected an existing AddOns directory' }
$destination = [IO.Path]::GetFullPath((Join-Path $parent $Addon))
if ((Split-Path -Parent $destination) -ne $parent) { throw 'Target escaped AddOns directory' }
if (Test-Path -LiteralPath $destination) {
    if ((Get-Item -LiteralPath $destination).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Refusing linked addon target' }
    $backup = Join-Path $repoRoot ('.local/backups/' + $Addon + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Path (Split-Path -Parent $backup) -Force | Out-Null
    Copy-Item -LiteralPath $destination -Destination $backup -Recurse
}
New-Item -ItemType Directory -Path $destination -Force | Out-Null
Get-ChildItem -LiteralPath $source | Copy-Item -Destination $destination -Recurse -Force
$count=0
foreach ($file in Get-ChildItem -LiteralPath $source -File -Recurse) {
    $relative=$file.FullName.Substring($source.Length).TrimStart('\','/')
    if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath (Join-Path $destination $relative)).Hash) { throw "Hash mismatch: $relative" }
    $count++
}
Write-Output "Installed $Addon; verified $count files. No SavedVariables or unrelated addon was changed. Client activation remains unverified."
