#Requires -Version 5.1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Root = $PSScriptRoot
$Excluded = @('.git')
$MergedPack = 'shiguang-modules-rp'
$HasErrors = $false

$Packs = Get-ChildItem -Path $Root -Directory | Where-Object { $Excluded -notcontains $_.Name } | Sort-Object Name

Write-Host '=== 1. 材質包基本檢查 (pack.mcmeta / pack.png / .zip / sha1.txt / namespace) ===' -ForegroundColor Cyan
$SourcePacks = @()
$NamespaceOwners = @{}

foreach ($pack in $Packs) {
    $dir = $pack.FullName
    $name = $pack.Name
    $hasMcmeta = Test-Path (Join-Path $dir 'pack.mcmeta')
    $hasPng = Test-Path (Join-Path $dir 'pack.png')
    $zips = @(Get-ChildItem -Path $dir -Filter '*.zip' -File)
    $sha1File = Join-Path $dir 'sha1.txt'
    $hasSha1 = Test-Path $sha1File

    $issues = @()
    $fatalIssues = @()

    if (-not $hasMcmeta) { $issues += '缺 pack.mcmeta' }
    if (-not $hasPng) { $issues += '缺 pack.png' }
    if ($zips.Count -eq 0) { $issues += '缺 .zip' }
    elseif ($zips.Count -gt 1) { $issues += "多個 .zip ($($zips.Count))" }

    if (-not $hasSha1) {
        $issues += '缺 sha1.txt'
    } elseif ($zips.Count -eq 1) {
        $expected = (Get-Content $sha1File -Raw).Trim().ToLowerInvariant()
        $actual = (Get-FileHash -Path $zips[0].FullName -Algorithm SHA1).Hash.ToLowerInvariant()
        if ($expected -ne $actual) {
            $issues += 'sha1.txt 與 .zip 不符'
        }
    }

    $assetsDir = Join-Path $dir 'assets'
    $nsList = @()
    if (Test-Path $assetsDir) {
        $nsList = @(Get-ChildItem -Path $assetsDir -Directory | Select-Object -ExpandProperty Name)
    }

    if ($name -ne 'shiguang-rp' -and $name -ne $MergedPack) {
        if ($nsList -contains 'minecraft') {
            $fatalIssues += '禁止: 非 shiguang-rp 含 minecraft 覆寫'
        }
        if ($nsList.Count -gt 1) {
            $fatalIssues += "禁止: 獨立包含多個 namespace ($($nsList -join ', '))"
        }
        foreach ($ns in $nsList) {
            if ($ns -notmatch '^[a-z0-9_]+$') {
                $issues += "namespace 非 snake_case ($ns)"
            }
        }
    }

    if ($name -ne $MergedPack) {
        foreach ($ns in $nsList) {
            if (-not $NamespaceOwners.ContainsKey($ns)) {
                $NamespaceOwners[$ns] = New-Object System.Collections.Generic.List[string]
            }
            $NamespaceOwners[$ns].Add($name)
        }
        $SourcePacks += $pack
    }

    $allIssues = $fatalIssues + $issues
    if ($fatalIssues.Count -gt 0) {
        $HasErrors = $true
    }
    $status = if ($allIssues.Count -eq 0) { 'OK' } else { $allIssues -join '; ' }
    $color = if ($fatalIssues.Count -gt 0) { 'Red' } elseif ($issues.Count -gt 0) { 'Yellow' } else { 'Green' }
    Write-Host ("[{0}] {1} | ns: {2} | {3}" -f $name, ($zips.Name -join ','), ($nsList -join ','), $status) -ForegroundColor $color
}

Write-Host ''
Write-Host '=== 2. 跨材質包 Namespace 重複檢查 (排除 shiguang-modules-rp) ===' -ForegroundColor Cyan
$NsDups = @($NamespaceOwners.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 })
if ($NsDups.Count -eq 0) {
    Write-Host '無任何跨包 Namespace 重複。' -ForegroundColor Green
} else {
    $HasErrors = $true
    foreach ($dup in $NsDups) {
        Write-Host ("重複 Namespace: {0} -> {1}" -f $dup.Key, ($dup.Value -join ', ')) -ForegroundColor Red
    }
}

Write-Host ''
Write-Host '=== 3. 跨材質包完整路徑重複檢查 (排除 shiguang-modules-rp) ===' -ForegroundColor Cyan
$PathMap = @{}
foreach ($pack in $SourcePacks) {
    $assetsDir = Join-Path $pack.FullName 'assets'
    if (-not (Test-Path $assetsDir)) { continue }
    $files = Get-ChildItem -Path $assetsDir -Recurse -File
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($assetsDir.Length + 1).Replace('\', '/')
        if (-not $PathMap.ContainsKey($rel)) {
            $PathMap[$rel] = New-Object System.Collections.Generic.List[string]
        }
        $PathMap[$rel].Add($pack.Name)
    }
}

$ExactDups = @($PathMap.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 })
if ($ExactDups.Count -eq 0) {
    Write-Host '無任何跨包完整路徑重複。' -ForegroundColor Green
} else {
    $HasErrors = $true
    foreach ($dup in $ExactDups) {
        Write-Host ("重複路徑: {0} -> {1}" -f $dup.Key, ($dup.Value -join ', ')) -ForegroundColor Red
    }
}

Write-Host ''
Write-Host '=== 4. 跨 Namespace 同名 items/*.json 檢查 (僅供參考) ===' -ForegroundColor Cyan
$ItemNameMap = @{}
foreach ($pack in $SourcePacks) {
    $assetsDir = Join-Path $pack.FullName 'assets'
    if (-not (Test-Path $assetsDir)) { continue }
    $itemFiles = Get-ChildItem -Path $assetsDir -Recurse -File -Filter '*.json' | Where-Object {
        $_.FullName -match '[\\/]items[\\/]'
    }
    foreach ($f in $itemFiles) {
        $ns = $f.FullName.Substring($assetsDir.Length + 1).Split('\')[0]
        $entry = "$($pack.Name) ($ns)"
        if (-not $ItemNameMap.ContainsKey($f.Name)) {
            $ItemNameMap[$f.Name] = New-Object System.Collections.Generic.List[string]
        }
        $ItemNameMap[$f.Name].Add($entry)
    }
}

$ItemDups = @($ItemNameMap.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 })
if ($ItemDups.Count -eq 0) {
    Write-Host '無跨 Namespace 同名 items/*.json。' -ForegroundColor Green
} else {
    foreach ($dup in $ItemDups) {
        Write-Host ("同名 item 定義: {0} -> {1}" -f $dup.Key, ($dup.Value -join ', ')) -ForegroundColor Yellow
    }
}

if ($HasErrors) {
    Write-Host ''
    Write-Host '稽核失敗：偵測到硬性衝突或違規覆寫，請修正後再打包。' -ForegroundColor Red
    exit 1
}
exit 0
