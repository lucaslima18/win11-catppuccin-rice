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

# Asks a question. In the terminal it is a normal Read-Host; inside win11-catppuccin.exe
# (RICE_UI set) Read-Host does not show its prompt when the input is piped, so the
# question goes out as a '::prompt::' line and the window shows it with answer buttons.
function Read-Answer([string]$Prompt) {
    if ($env:RICE_UI) {
        Write-Host "::prompt::$($Prompt.Trim())"
        return Read-Host
    }
    return Read-Host $Prompt
}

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
    'windhawk',                  # turns the Windows taskbar into a dock (Taskbar Styler mod)
    'flow-launcher',             # app launcher (rofi-like), Win key or Alt + Space
    'autohotkey',                # makes the Win key open Flow Launcher
    'librehardwaremonitor',      # CPU temperature for the bar
    'fastfetch',                 # terminal fetch
    'oh-my-posh'                 # terminal prompt
)

# Extra 'choco uninstall' arguments for packages with quirks.
# windhawk: its own script already runs Windhawk's uninstaller; Chocolatey's auto uninstaller
# then tries again, can't find the files and marks the uninstall as failed.
$ChocoUninstallArgs = @{
    'windhawk' = @('--skip-autouninstaller')
}

# Every file the installer copies, so the uninstaller can restore or remove it
$RiceConfigDir = "$env:USERPROFILE\.config\catppuccin-rice"
$AhkScript     = Join-Path $RiceConfigDir 'win-launcher.ahk'
$Configs = @(
    @{ From = 'yasb\config.yaml';         To = "$env:USERPROFILE\.config\yasb\config.yaml" },
    @{ From = 'yasb\styles.css';          To = "$env:USERPROFILE\.config\yasb\styles.css" },
    @{ From = 'ahk\win-launcher.ahk';     To = $AhkScript },
    @{ From = 'cute-borders\config.yaml'; To = "$env:USERPROFILE\.cuteborders\config.yaml" },
    @{ From = 'fastfetch\config.jsonc';   To = "$env:USERPROFILE\.config\fastfetch\config.jsonc" }
)

# Windhawk keeps each mod's settings in the registry: <WindhawkModsKey>\<mod id>\Settings
$WindhawkModsKey     = 'HKLM:\SOFTWARE\Windhawk\Engine\Mods'
$TaskbarStylerId     = 'windows-11-taskbar-styler'
$TaskbarStylerConfig = Join-Path $Root 'windhawk\taskbar-styler.json'

# LibreHardwareMonitor: web server on localhost:8085, read by the YASB cpu_temp widget
$LhmPort     = 8085
$LhmTaskName = 'LibreHardwareMonitor'     # same name LHM uses for its own "Run on Windows startup"

# Legacy: Thide hid the taskbar in older versions of the rice (uninstall still cleans it up)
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
#   components            things the rice added outside Chocolatey (cute-borders, yasb-autostart, taskbar-styler, ...)
#   created_paths         files and folders that did not exist before the rice
#   registry              registry values the rice changed, with what they were before
function Get-State {
    $state = @{
        chocolatey_installed = $false
        packages             = @()
        removed_packages     = @()
        components           = @()
        created_paths        = @()
        registry             = @()
    }
    if (Test-Path $StateFile) {
        $saved = Get-Content $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($key in @($state.Keys)) {
            if ($null -eq $saved.$key) { continue }
            # Assigned in each branch on purpose: a one-item array returned by 'if'
            # is unwrapped to a single value, and '+=' on a string concatenates
            if ($key -eq 'chocolatey_installed') { $state[$key] = [bool]$saved.$key }
            else { $state[$key] = @($saved.$key | Where-Object { $_ }) }
        }
        # Repair state files written while that bug existed ("windhawkyasb..." in one string)
        $state.packages         = @(Split-JoinedNames $state.packages ($RicePackages + 'powertoys'))
        $state.removed_packages = @(Split-JoinedNames $state.removed_packages @('powertoys'))
        $state.components       = @(Split-JoinedNames $state.components $KnownComponents)
    }
    return $state
}

# Components the installer records with Add-Component
$KnownComponents = @('cute-borders', 'taskbar-styler', 'lhm-autostart', 'yasb-autostart', 'thide')

# Splits strings that are several known names glued together; anything else is kept as is
function Split-JoinedNames($values, $known) {
    $byLength = @($known | Sort-Object Length -Descending)
    foreach ($value in @($values)) {
        if (-not ($value -is [string]) -or $known -contains $value) { $value; continue }
        $parts = @(); $rest = $value
        while ($rest) {
            $match = $byLength | Where-Object { $rest.StartsWith($_) } | Select-Object -First 1
            if (-not $match) { break }
            $parts += $match
            $rest = $rest.Substring($match.Length)
        }
        if ($rest) { $value } else { $parts }
    }
}

function Save-State($state) {
    $json = [PSCustomObject]@{
        chocolatey_installed = $state.chocolatey_installed
        packages             = @($state.packages | Select-Object -Unique)
        removed_packages     = @($state.removed_packages | Select-Object -Unique)
        components           = @($state.components | Select-Object -Unique)
        created_paths        = @($state.created_paths | Select-Object -Unique)
        registry             = @($state.registry)
        updated_at           = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    } | ConvertTo-Json -Depth 5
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
    # The launcher stub in the root folder survives updates (the app-x.y.z folders change)
    $stub = "$env:LOCALAPPDATA\FlowLauncher\Flow.Launcher.exe"
    if (Test-Path $stub) { return $stub }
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

# Creates a startup shortcut once and records it, so uninstall removes it
function Add-TrackedStartupShortcut($state, $name, $target, $arguments = '') {
    $lnk = Join-Path $StartupDir "$name.lnk"
    if (Test-Path $lnk) { return }
    Register-NewFile $state $lnk
    New-StartupShortcut $name $target $arguments
}

function Find-AhkExe {
    # AutoHotkey v2 installs to Program Files\AutoHotkey\v2
    Get-ChildItem "$env:ProgramFiles\AutoHotkey" -Filter 'AutoHotkey64.exe' -Recurse -ErrorAction SilentlyContinue |
        Sort-Object { $_.FullName -notmatch '\\v2\\' } |
        Select-Object -First 1 -ExpandProperty FullName
}

function Find-LhmExe {
    $chocoRoot = if ($env:ChocolateyInstall) { $env:ChocolateyInstall } else { "$env:ProgramData\chocolatey" }
    $dirs = @("$chocoRoot\lib\librehardwaremonitor", "$env:ProgramFiles\LibreHardwareMonitor")
    Get-ChildItem $dirs -Filter 'LibreHardwareMonitor.exe' -Recurse -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}

# Latest release of a GitHub repo, without the GitHub API (its 60 requests/hour limit
# made downloads fail with 403). github.com/<repo>/releases/latest redirects to the
# newest tag, and the expanded_assets page lists the download links.
function Get-LatestGitHubAsset($repo, $assetPattern) {
    $resp  = Invoke-WebRequest "https://github.com/$repo/releases/latest" -UseBasicParsing
    $final = if ($resp.BaseResponse.ResponseUri) { $resp.BaseResponse.ResponseUri.AbsoluteUri }   # Windows PowerShell 5.1
             else { $resp.BaseResponse.RequestMessage.RequestUri.AbsoluteUri }                   # PowerShell 7
    $tag   = $final -replace '^.*/releases/tag/', ''
    $html  = (Invoke-WebRequest "https://github.com/$repo/releases/expanded_assets/$tag" -UseBasicParsing).Content
    $link  = [regex]::Matches($html, "/$repo/releases/download/[^`"]+") | ForEach-Object { $_.Value } |
        Where-Object { ($_ -split '/')[-1] -like $assetPattern } | Select-Object -First 1
    if (-not $link) { throw "no asset matching '$assetPattern' in $repo $tag" }
    return @{ Tag = $tag; Url = "https://github.com$link"; Name = ($link -split '/')[-1] }
}

# Sets a registry value and records what was there before (only the first time),
# so uninstall.ps1 can put the original back or delete the value.
function Set-TrackedRegistryValue($state, $path, $name, $value, $type = 'DWord') {
    $record = $null
    $known = $state.registry | Where-Object { $_.path -eq $path -and $_.name -eq $name }
    if (-not $known) {
        $item = Get-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue
        $record = [PSCustomObject]@{
            path    = $path
            name    = $name
            existed = [bool]$item
            value   = if ($item) { $item.$name } else { $null }
            type    = $type
        }
        $state.registry += $record
        Save-State $state
    }
    try {
        if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
        Set-ItemProperty -Path $path -Name $name -Value $value -Type $type
    }
    catch {
        # Nothing changed, so there is nothing for uninstall to undo
        if ($record) {
            $state.registry = @($state.registry | Where-Object { $_ -ne $record })
            Save-State $state
        }
        throw
    }
}

# Writes a Windhawk mod's settings the same way the Windhawk UI does:
# nested settings are flattened (controlStyles[0].styles[1]), numbers and
# booleans become DWORDs, the rest strings, and SettingsChangeTime tells
# the running mod to reload them.
function ConvertTo-WindhawkFlatSettings($settings) {
    $flat = [ordered]@{}
    function Add-Flat($value, $key) {
        if ($value -is [System.Collections.IList]) {
            for ($i = 0; $i -lt $value.Count; $i++) { Add-Flat $value[$i] "$key[$i]" }
        }
        elseif ($value -is [System.Management.Automation.PSCustomObject]) {   # a JSON object
            foreach ($p in $value.PSObject.Properties) {
                Add-Flat $p.Value $(if ($key) { "$key.$($p.Name)" } else { $p.Name })
            }
        }
        elseif ($value -is [bool]) { $flat[$key] = [int]$value }
        else { $flat[$key] = $value }
    }
    Add-Flat $settings ''
    return $flat
}

function Set-WindhawkModSettings($modId, $settings) {
    $flat = ConvertTo-WindhawkFlatSettings $settings

    $modKey      = Join-Path $WindhawkModsKey $modId
    $settingsKey = Join-Path $modKey 'Settings'
    if (Test-Path $settingsKey) { Remove-Item $settingsKey -Recurse -Force }
    New-Item -Path $settingsKey -Force | Out-Null
    foreach ($k in $flat.Keys) {
        $v = $flat[$k]
        if ($v -is [int] -or $v -is [long]) {
            New-ItemProperty -Path $settingsKey -Name $k -Value ([int]$v) -PropertyType DWord -Force | Out-Null
        }
        else {
            New-ItemProperty -Path $settingsKey -Name $k -Value ([string]$v) -PropertyType String -Force | Out-Null
        }
    }
    $now = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() -band 0x7FFFFFFF)
    New-ItemProperty -Path $modKey -Name 'SettingsChangeTime' -Value $now -PropertyType DWord -Force | Out-Null
    return $flat.Count
}
