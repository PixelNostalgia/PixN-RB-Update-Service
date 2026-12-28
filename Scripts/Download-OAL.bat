<# : batch
@echo off
title Open Arcade Loader Updater
REM Text color code for Light Green is A
set "colorCode=A"
color %colorCode%
ping -n 2 127.0.0.1 >nul
echo.

set "SCRIPT_FILE=%~f0"
set "SCRIPT_DIR=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([IO.File]::ReadAllText($env:SCRIPT_FILE))"
set "RC=%errorlevel%"
REM pause
exit /b %RC%
exit
#>

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # much faster downloads
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$repo  = 'openarcadeloader/openarcadeloader'
$asset = 'open-arcade-loader-win64-full.zip'
$out   = Join-Path $env:SCRIPT_DIR $asset
$part  = "$out.part"
$versionFile = Join-Path $env:SCRIPT_DIR 'OAL.ver.txt'

try {
    $headers = @{ 'User-Agent' = 'oal-downloader' }
    $releases = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases?per_page=30" -Headers $headers

    # Newest stable release first; fall back to pre-releases if there is no stable one
    $candidates = @($releases | Where-Object { -not $_.draft -and ($_.assets.name -contains $asset) } |
        Sort-Object { [datetime]$_.published_at } -Descending)
    $release = $candidates | Where-Object { -not $_.prerelease } | Select-Object -First 1
    if (-not $release) { $release = $candidates | Select-Object -First 1 }
    if (-not $release) { throw "No recent release contains $asset" }

    $file = $release.assets | Where-Object { $_.name -eq $asset } | Select-Object -First 1

    $last = $null
    if (Test-Path -LiteralPath $versionFile) {
        $last = "$(Get-Content -LiteralPath $versionFile -TotalCount 1)".Trim()
    }
    if ($last -eq $release.tag_name) {
        Write-Host "Already up to date ($last). Nothing to download."
        exit 0
    }
    if ($last) { Write-Host "New version available: $last -> $($release.tag_name)" }

    Write-Host "Downloading $asset ($($release.tag_name))..."
    Invoke-WebRequest -Uri $file.browser_download_url -OutFile $part -Headers $headers -UseBasicParsing

    if ((Get-Item -LiteralPath $part).Length -ne $file.size) { throw 'Download is incomplete (size mismatch)' }
    Move-Item -LiteralPath $part -Destination $out -Force

    Set-Content -LiteralPath $versionFile -Value $release.tag_name
    Write-Host "Saved to $out"
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force }
    exit 1
}
