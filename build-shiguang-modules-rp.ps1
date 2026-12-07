#Requires -Version 5.1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ResourcePackRoot = $PSScriptRoot
$AuditScript = Join-Path $ResourcePackRoot 'audit-resourcepacks.ps1'
if (Test-Path $AuditScript) {
    Write-Host 'Running audit-resourcepacks.ps1 before build...'
    & $AuditScript
    if ($LASTEXITCODE -ne 0) {
        throw 'Resource pack audit failed. Aborting build.'
    }
}

$TargetDir = Join-Path $ResourcePackRoot 'shiguang-modules-rp'
$TargetAssets = Join-Path $TargetDir 'assets'
$ZipName = 'ShiguangModulesRP.zip'
$ZipPath = Join-Path $TargetDir $ZipName
$Sha1Path = Join-Path $TargetDir 'sha1.txt'
$SevenZip = 'C:\Program Files\7-Zip\7z.exe'

if (-not (Test-Path $SevenZip)) {
    throw "7-Zip not found at $SevenZip"
}

$ExcludedDirs = @('shiguang-rp', 'shiguang-modules-rp', '.git')

if (Test-Path $TargetAssets) {
    Remove-Item -Path $TargetAssets -Recurse -Force
}
New-Item -Path $TargetAssets -ItemType Directory -Force | Out-Null

$SourcePacks = Get-ChildItem -Path $ResourcePackRoot -Directory | Where-Object {
    $ExcludedDirs -notcontains $_.Name -and (Test-Path (Join-Path $_.FullName 'assets'))
}

foreach ($pack in $SourcePacks) {
    $srcAssets = Join-Path $pack.FullName 'assets'
    Write-Host "Merging $($pack.Name)..."
    Copy-Item -Path (Join-Path $srcAssets '*') -Destination $TargetAssets -Recurse -Force
}

if (Test-Path $ZipPath) {
    Remove-Item -Path $ZipPath -Force
}

Push-Location $TargetDir
try {
    & $SevenZip a -tzip $ZipName 'pack.mcmeta' 'pack.png' 'assets' '-x!*.zip' '-x!sha1.txt' '-x!.git*' '-x!*.ps1' '-x!*.md' | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "7-Zip exited with code $LASTEXITCODE"
    }
} finally {
    Pop-Location
}

$hash = (Get-FileHash -Path $ZipPath -Algorithm SHA1).Hash.ToLowerInvariant()
[System.IO.File]::WriteAllText($Sha1Path, $hash, (New-Object System.Text.UTF8Encoding($false)))

Write-Host "Built: $ZipPath"
Write-Host "SHA1:  $hash"
