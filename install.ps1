<#
.SYNOPSIS
  Install, update or remove cmux for Windows.

.DESCRIPTION
  Copies cmux.exe and cmux-tui-hook.exe to %LOCALAPPDATA%\Programs\cmux and adds that
  folder to your user PATH. No administrator rights are needed.

  Run it from an unzipped release folder to install those files, or pass -Download to
  fetch the latest release from GitHub first.

.EXAMPLE
  .\install.ps1                 # install from the folder this script is in
  .\install.ps1 -Download       # download the latest release, then install it
  .\install.ps1 -Uninstall      # remove cmux and its PATH entry
#>
[CmdletBinding()]
param(
    [switch]$Download,
    [switch]$Uninstall,
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\cmux'),
    [string]$Repo = 'Resbi-Anik/cmux-windows'
)

$ErrorActionPreference = 'Stop'
$files = @('cmux.exe', 'cmux-tui-hook.exe')

function Get-UserPath {
    $value = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($null -eq $value) { return }
    # Callers wrap this in @(...): PowerShell unrolls a one-entry result into a plain string.
    $value -split ';' | Where-Object { $_ -ne '' }
}

function Set-UserPath([string[]]$entries) {
    [Environment]::SetEnvironmentVariable('Path', ($entries -join ';'), 'User')
}

if ($Uninstall) {
    if (Test-Path $InstallDir) {
        Remove-Item -Recurse -Force $InstallDir
        Write-Host "Removed $InstallDir"
    }
    $remaining = @(@(Get-UserPath) | Where-Object { $_.TrimEnd('\') -ne $InstallDir.TrimEnd('\') })
    Set-UserPath $remaining
    Write-Host 'Removed cmux from your user PATH. Open a new terminal for it to take effect.'
    Write-Host "Session state, if any, stays in $env:LOCALAPPDATA\cmux-tui."
    return
}

$source = $PSScriptRoot
$temp = $null
if ($Download) {
    $temp = Join-Path ([IO.Path]::GetTempPath()) ("cmux-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Path $temp | Out-Null
    $zip = Join-Path $temp 'cmux-windows-x86_64.zip'
    $base = "https://github.com/$Repo/releases/latest/download"
    Write-Host "Downloading $base/cmux-windows-x86_64.zip"
    Invoke-WebRequest -UseBasicParsing -Uri "$base/cmux-windows-x86_64.zip" -OutFile $zip
    Invoke-WebRequest -UseBasicParsing -Uri "$base/cmux-windows-x86_64.zip.sha256" -OutFile "$zip.sha256"
    $expected = ((Get-Content "$zip.sha256" -Raw) -split '\s+')[0].ToLowerInvariant()
    $actual = (Get-FileHash -Algorithm SHA256 $zip).Hash.ToLowerInvariant()
    if ($expected -ne $actual) { throw "Checksum mismatch: expected $expected, got $actual" }
    Expand-Archive -Path $zip -DestinationPath $temp -Force
    $source = Join-Path $temp 'cmux'
}

foreach ($file in $files) {
    if (-not (Test-Path (Join-Path $source $file))) {
        throw "$file not found in $source. Unzip the release first, or run with -Download."
    }
}

$running = Get-Process -Name 'cmux' -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -and $_.Path.StartsWith($InstallDir, [StringComparison]::OrdinalIgnoreCase) }
if ($running) {
    throw "cmux is running from $InstallDir. Stop it first (cmux server stop, or close its windows), then rerun."
}

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
foreach ($file in $files + @('install.ps1', 'BUILD-INFO.txt', 'LICENSE-cmux.txt', 'LICENSE-ghostty.txt', 'THIRD_PARTY_LICENSES.md', 'ATTRIBUTIONS.md')) {
    $path = Join-Path $source $file
    $dest = Join-Path $InstallDir $file
    if ((Test-Path $path) -and ((Resolve-Path $path).Path -ne $dest)) { Copy-Item -Force $path $dest }
}
# Downloaded files carry the "from the internet" mark; clear it on what we installed.
Get-ChildItem $InstallDir | Unblock-File

$entries = @(Get-UserPath)
if (-not ($entries | Where-Object { $_.TrimEnd('\') -eq $InstallDir.TrimEnd('\') })) {
    Set-UserPath (@($entries) + @($InstallDir))
    Write-Host "Added $InstallDir to your user PATH."
}
$env:Path = "$InstallDir;$env:Path"

if ($temp) { Remove-Item -Recurse -Force $temp }

Write-Host ''
& (Join-Path $InstallDir 'cmux.exe') --version
Write-Host "Installed to $InstallDir"
Write-Host 'Open a new terminal (Windows Terminal recommended) and run: cmux'
