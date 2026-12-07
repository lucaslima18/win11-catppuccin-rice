# ============================================================
#  Shared helpers for install.ps1 and uninstall.ps1:
#  banner, logging, output, shared paths and install state.
#  Usage (from a script in the repo root):
#    $Root = $PSScriptRoot; $ScriptName = 'install.ps1'
#    . (Join-Path $Root 'lib\common.ps1')
# ============================================================

# --- Banner ----------------------------------------------------------------
. (Join-Path $Root 'lib\banner.ps1')

# --- Logging ---------------------------------------------------------------
# Dot-source this file after setting $Root and $ScriptName.
# Every run writes logs\<yyyy-MM-dd>-<n>.log, where <n> is the next run number
# for that day based on the files already in the folder (2026-12-07-1.log, -2.log, ...).
# Install and uninstall runs share the same numbering.
$StartTime = Get-Date
$LogDir    = Join-Path $Root 'logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

$today = $StartTime.ToString('yyyy-MM-dd')
$runs  = Get-ChildItem $LogDir -Filter "$today-*.log" -ErrorAction SilentlyContinue |
    ForEach-Object { if ($_.BaseName -match "^$today-(\d+)$") { [int]$Matches[1] } }
$RunNumber = if ($runs) { ($runs | Measure-Object -Maximum).Maximum + 1 } else { 1 }
$LogFile   = Join-Path $LogDir "$today-$RunNumber.log"
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false

# A hashtable keeps the counter shared between the helpers and the caller script
$Run = @{ Warnings = 0 }

# Line format: 2026-12-07 16:03:12.345 [INFO ] message
function Write-Log {
    param(
        [ValidateSet('INFO', 'OK', 'WARN', 'ERROR', 'DEBUG')][string]$Level,
        [string]$Message
    )
    $line = '{0} [{1,-5}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'), $Level, $Message
    [System.IO.File]::AppendAllText($LogFile, $line + [Environment]::NewLine, $Utf8NoBom)
}

function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Magenta; Write-Log INFO "==> $msg" }
function Ok($msg)   { Write-Host "    [ok] $msg" -ForegroundColor Green;  Write-Log OK $msg }
function Warn($msg) { Write-Host "    [!] $msg" -ForegroundColor Yellow;  Write-Log WARN $msg; $Run.Warnings++ }
function Fail($msg) { Write-Host "    [x] $msg" -ForegroundColor Red;     Write-Log ERROR $msg }

function Write-RunHeader {
    Write-Log INFO "Run #$RunNumber started ($ScriptName)"
    Write-Log INFO "User: $env:USERNAME | Machine: $env:COMPUTERNAME"
    Write-Log INFO "OS: $((Get-CimInstance Win32_OperatingSystem).Caption) ($([Environment]::OSVersion.Version))"
    Write-Log INFO "PowerShell: $($PSVersionTable.PSVersion)"
    Write-Log INFO "Script folder: $Root"
    Write-Host "    Log: $LogFile" -ForegroundColor DarkGray
}

function Write-RunSummary {
    $elapsed = (Get-Date) - $StartTime
    Write-Log INFO ("Run #{0} ({1}) finished in {2:mm\:ss} with {3} warning(s)" -f $RunNumber, $ScriptName, $elapsed, $Run.Warnings)
    Write-Host ("`nDone in {0:mm\:ss} with {1} warning(s)." -f $elapsed, $Run.Warnings) -ForegroundColor Magenta
    Write-Host "Log: $LogFile" -ForegroundColor DarkGray
}

function Assert-Admin {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Fail "Please open PowerShell as Administrator and run this script again."
        exit 1
    }
    Write-Log INFO "Running as administrator"
}

# --- Shared paths ----------------------------------------------------------
# Chocolatey packages that make up the rice
$RicePackages = @(
    'nerd-fonts-jetbrainsmono',  # font for the bar and the terminal
    'powershell-core',           # PowerShell 7
    'yasb',                      # top bar
    'windhawk',                  # Start menu / notification tweaks
    'flow-launcher',             # app launcher (rofi-like), Alt + Space
    'fastfetch',                 # terminal fetch
    'oh-my-posh'                 # terminal prompt
)

# Every file the installer copies, so the uninstaller can restore or remove it
$Configs = @(
    @{ From = 'yasb\config.yaml';         To = "$env:USERPROFILE\.config\yasb\config.yaml" },
    @{ From = 'yasb\styles.css';          To = "$env:USERPROFILE\.config\yasb\styles.css" },
    @{ From = 'yasb\.env';                To = "$env:USERPROFILE\.config\yasb\.env" },   # create it from yasb\.env.example
    @{ From = 'cute-borders\config.yaml'; To = "$env:USERPROFILE\.cuteborders\config.yaml" },
    @{ From = 'fastfetch\config.jsonc';   To = "$env:USERPROFILE\.config\fastfetch\config.jsonc" }
)

$ThideDir       = Join-Path $env:LOCALAPPDATA 'thide'
$CuteBordersDir = Join-Path $env:LOCALAPPDATA 'cute-borders'
$StartupDir     = [Environment]::GetFolderPath('Startup')
$StateFile      = Join-Path $Root 'state.json'

# Flow Launcher keeps its themes and settings in %APPDATA%\FlowLauncher
$FlowDir        = Join-Path $env:APPDATA 'FlowLauncher'
$FlowThemeName  = 'Catppuccin Mocha'
$FlowThemeFile  = Join-Path $FlowDir "Themes\$FlowThemeName.xaml"
$FlowSettings   = Join-Path $FlowDir 'Settings\Settings.json'
$FlowThemeUrl   = 'https://raw.githubusercontent.com/catppuccin/flow-launcher/main/themes/Catppuccin%20Mocha.xaml'

# --- State -----------------------------------------------------------------
# state.json records every change install.ps1 makes, so uninstall.ps1 can
# put the machine back exactly as it was before the rice:
#   chocolatey_installed  Chocolatey itself was installed by the rice
#   packages              Chocolatey packages the rice installed (pre-existing ones are not listed)
#   removed_packages      packages the rice removed (e.g. PowerToys), reinstalled on uninstall
#   components            things the rice added outside Chocolatey (thide, cute-borders, yasb-autostart, ...)
#   created_paths         files and folders that did not exist before the rice
function Get-State {
    $state = @{
        chocolatey_installed = $false
        packages             = @()
        removed_packages     = @()
        components           = @()
        created_paths        = @()
    }
    if (Test-Path $StateFile) {
        $saved = Get-Content $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($key in @($state.Keys)) {
            if ($null -ne $saved.$key) {
                $state[$key] = if ($key -eq 'chocolatey_installed') { [bool]$saved.$key } else { @($saved.$key | Where-Object { $_ }) }
            }
        }
    }
    return $state
}

function Save-State($state) {
    $json = [PSCustomObject]@{
        chocolatey_installed = $state.chocolatey_installed
        packages             = @($state.packages | Select-Object -Unique)
        removed_packages     = @($state.removed_packages | Select-Object -Unique)
        components           = @($state.components | Select-Object -Unique)
        created_paths        = @($state.created_paths | Select-Object -Unique)
        updated_at           = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    } | ConvertTo-Json
    [System.IO.File]::WriteAllText($StateFile, $json, $Utf8NoBom)
}

# Creates a folder and records every level that did not exist yet
function New-TrackedDirectory($state, $path) {
    $missing = @()
    $p = $path
    while ($p -and -not (Test-Path $p)) { $missing += $p; $p = Split-Path $p }
    if ($missing.Count -gt 0) {
        New-Item -ItemType Directory -Force -Path $path | Out-Null
        $state.created_paths += $missing
        Save-State $state
    }
}

# Records a file as created by the rice if it does not exist yet
function Register-NewFile($state, $path) {
    if (-not (Test-Path $path)) {
        $state.created_paths += $path
        Save-State $state
    }
}

function Add-Component($state, $name) {
    $state.components += $name
    Save-State $state
}

function Test-ChocoPackage($name) {
    # Chocolatey keeps one folder per installed package
    $chocoRoot = if ($env:ChocolateyInstall) { $env:ChocolateyInstall } else { "$env:ProgramData\chocolatey" }
    return Test-Path (Join-Path $chocoRoot "lib\$name")
}

function Find-YasbExe {
    $dirs = @("$env:ProgramFiles\YASB", "${env:ProgramFiles(x86)}\YASB", "$env:LOCALAPPDATA\Programs\YASB")
    Get-ChildItem $dirs -Filter 'yasb.exe' -Recurse -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}

function Find-FlowExe {
    Get-ChildItem "$env:LOCALAPPDATA\FlowLauncher" -Filter 'Flow.Launcher.exe' -Recurse -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1 -ExpandProperty FullName
}

function New-StartupShortcut($name, $target, $arguments = '') {
    $shell    = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $StartupDir "$name.lnk"))
    $shortcut.TargetPath = $target
    $shortcut.Arguments  = $arguments
    $shortcut.Save()
}
