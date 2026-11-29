param([Parameter(Mandatory=$true)][ValidatePattern('^[A-Za-z][A-Za-z0-9]{2,49}$')][string]$Addon)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repoRoot "addons/$Addon"
$source = Join-Path $project "addon/$Addon"
if (-not (Test-Path -LiteralPath (Join-Path $source "$Addon.toc"))) { throw 'Unknown addon' }
$build = Join-Path $project 'tools/build.cjs'
if (Test-Path -LiteralPath $build) { & node $build; if ($LASTEXITCODE -ne 0) { throw 'Build failed' } }
$toc = Get-Content -LiteralPath (Join-Path $source "$Addon.toc") -Raw
$version = [regex]::Match($toc, '(?m)^## Version: ([a-zA-Z0-9.-]+)').Groups[1].Value
if (-not $version) { throw 'Missing version' }
$artifacts = Join-Path $repoRoot 'artifacts'
New-Item -ItemType Directory -Path $artifacts -Force | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zipPath = Join-Path $artifacts "$Addon-$version.zip"
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath }
[IO.Compression.ZipFile]::CreateFromDirectory((Join-Path $project 'addon'), $zipPath)
$zip = [IO.Compression.ZipFile]::OpenRead($zipPath)
try {
    foreach ($entry in $zip.Entries) {
        if (-not $entry.FullName.StartsWith("$Addon/") -or $entry.FullName -match 'SavedVariables|WTF/|node_modules|\.git/') { throw 'Unexpected addon ZIP content' }
    }
    Write-Output "Runtime package: $Addon-$version.zip; entries: $($zip.Entries.Count)"
} finally { $zip.Dispose() }

# Include the whole public workshop as corresponding source: workspace dependencies,
# preferred modular sources, build scripts, licenses, tests and docs.
$sourceZip = Join-Path $artifacts "$Addon-$version-source.zip"
if (Test-Path -LiteralPath $sourceZip) { Remove-Item -LiteralPath $sourceZip }
$archive = [IO.Compression.ZipFile]::Open($sourceZip, [IO.Compression.ZipArchiveMode]::Create)
try {
    $files = @(Get-ChildItem -LiteralPath $repoRoot -File)
    foreach ($directory in @('addons','tools','docs','config','ci','.github')) {
        $folder = Join-Path $repoRoot $directory
        if (Test-Path -LiteralPath $folder) { $files += Get-ChildItem -LiteralPath $folder -File -Recurse }
    }
    foreach ($file in $files) {
        $relative = $file.FullName.Substring($repoRoot.Length).TrimStart('\','/').Replace('\','/')
        if ($relative -match '(^|/)(node_modules|backups|dist|data|WTF|SavedVariables)/' -or $relative -eq 'config/local.json' -or $relative -match '\.local\.json$' -or $relative -eq 'addons/TrailCanvas/addon/TrailCanvas/Core/Main.lua') { continue }
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, "wow-forever-addons/$relative") | Out-Null
    }
} finally { $archive.Dispose() }
Get-FileHash -LiteralPath $zipPath,$sourceZip -Algorithm SHA256 | Select-Object Hash,Path
