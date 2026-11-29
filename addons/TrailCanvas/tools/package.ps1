$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
& node (Join-Path $PSScriptRoot 'build.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Runtime build failed' }
$addonRoot = Join-Path $projectRoot 'addon/TrailCanvas'
$tocPath = Join-Path $addonRoot 'TrailCanvas.toc'
$versionMatch = [regex]::Match((Get-Content -LiteralPath $tocPath -Raw), '(?m)^## Version: (.+)$')
$version = $versionMatch.Groups[1].Value.Trim()
if ($version -notmatch '^[a-zA-Z0-9.-]+$') { throw 'Invalid version' }
$distRoot = Join-Path $projectRoot 'dist'
New-Item -ItemType Directory -Path $distRoot -Force | Out-Null
$zipPath = Join-Path $distRoot "TrailCanvas-$version.zip"
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory((Join-Path $projectRoot 'addon'), $zipPath)
$zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
try {
    $bad = @($zip.Entries | Where-Object { -not $_.FullName.StartsWith('TrailCanvas/') -or $_.FullName -match 'SavedVariables|node_modules|\.git/' })
    if ($bad.Count) { throw 'Invalid release archive structure' }
    Write-Output "Package: $zipPath"
    Write-Output "Entries: $($zip.Entries.Count)"
} finally { $zip.Dispose() }
Get-FileHash -LiteralPath $zipPath -Algorithm SHA256 | Select-Object Hash, Path

# Complete preferred source form, including build scripts and exact upstream modules.
$sourceZipPath = Join-Path $distRoot "TrailCanvas-$version-source.zip"
if (Test-Path -LiteralPath $sourceZipPath) { Remove-Item -LiteralPath $sourceZipPath }
$archive = [IO.Compression.ZipFile]::Open($sourceZipPath, [IO.Compression.ZipArchiveMode]::Create)
try {
    $sourceFiles = @('README.md','AGENTS.md','package.json','package-lock.json','.gitignore') | ForEach-Object { Get-Item -LiteralPath (Join-Path $projectRoot $_) }
    foreach ($directory in @('addon','src','tools','tests','wiki')) { $sourceFiles += Get-ChildItem -LiteralPath (Join-Path $projectRoot $directory) -File -Recurse }
    foreach ($file in $sourceFiles) {
        $relative = $file.FullName.Substring($projectRoot.Length).TrimStart('\','/').Replace('\','/')
        if ($relative -eq 'addon/TrailCanvas/Core/Main.lua') { continue }
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, "TrailCanvas-source/$relative") | Out-Null
    }
} finally { $archive.Dispose() }
Write-Output "Corresponding source: $sourceZipPath"
Get-FileHash -LiteralPath $sourceZipPath -Algorithm SHA256 | Select-Object Hash, Path
