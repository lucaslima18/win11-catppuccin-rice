# ============================================================
#  Builds win11-catppuccin-tui.exe from launcher\Launcher.cs
#  Uses csc.exe from the .NET Framework that ships with Windows 10/11,
#  so nothing needs to be installed.
#    Set-ExecutionPolicy Bypass -Scope Process -Force; .\build.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
if (-not (Test-Path $csc)) {
    Write-Host "csc.exe not found (.NET Framework 4.x is missing)." -ForegroundColor Red
    exit 1
}

$out      = Join-Path $Root 'win11-catppuccin-tui.exe'
$source   = Join-Path $Root 'launcher\Launcher.cs'
$manifest = Join-Path $Root 'launcher\app.manifest'
$icon     = Join-Path $Root 'launcher\icon.ico'

$cscArgs = @('/nologo', '/target:exe', '/optimize+', "/out:$out", "/win32manifest:$manifest")
if (Test-Path $icon) { $cscArgs += "/win32icon:$icon" }
$cscArgs += $source

& $csc @cscArgs
if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed." -ForegroundColor Red
    exit 1
}
Write-Host "Built $out" -ForegroundColor Green
