# ============================================================
#  Catppuccin Mocha rice - installer
#  Based on "Simple Windows 11 Catppuccin Mocha Rice" (r/desktops)
#
#  🔥 Build a minimalist Catppuccin Mocha rice for Windows 11! 🚀
#  ⚡ Developed By: Lucas Amorim (AKA: Kakaroto)
#  📧 Email: lucas.ala1999@gmail.com
#  🐙 GitHub: https://github.com/lucaslima18
#  🔗 LinkedIn: https://www.linkedin.com/in/lucas-amorim-b09691173/
#
#  Run from a PowerShell window opened as ADMINISTRATOR:
#    Set-ExecutionPolicy Bypass -Scope Process -Force; .\install.ps1
#  To undo everything: .\uninstall.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$ScriptName = 'install.ps1'
. (Join-Path $Root 'lib\common.ps1')

# Any unexpected error stops the script, but is written to the log first
trap {
    $where = "$(Split-Path -Leaf $_.InvocationInfo.ScriptName):$($_.InvocationInfo.ScriptLineNumber)"
    $msg = "Unexpected error at ${where}: $($_.Exception.Message)"
    if (Get-Command Fail -ErrorAction SilentlyContinue) {
        Fail $msg
        Write-Host "`n    See the log: $LogFile" -ForegroundColor DarkGray
    }
    else {
        Write-Host "    [x] $msg" -ForegroundColor Red
        Write-Host "        $($_.InvocationInfo.Line.Trim())" -ForegroundColor DarkGray
    }
    exit 1
}

Show-Logo
Write-RunHeader

# --- 0. Require admin ------------------------------------------------------
Assert-Admin

# Everything this run changes goes into state.json (see lib\common.ps1)
$state = Get-State

# GitHub and the other download sites need TLS 1.2 (off by default on older .NET setups)
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072

# --- 1. Chocolatey ---------------------------------------------------------
Step "Chocolatey"
if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
    $env:Path += ";$env:ProgramData\chocolatey\bin"
    $state.chocolatey_installed = $true
    Save-State $state
    Ok "Chocolatey installed"
}
else {
    Ok "Chocolatey already installed"
}

# --- 1.1 Conflicts ---------------------------------------------------------
# PowerToys Run uses Alt + Space too, so it fights with Flow Launcher.
# Ask before removing it: PowerToys may have been installed on purpose.
# If removed, uninstall.ps1 reinstalls it.
Step "Checking for conflicts"
$powerToys = Get-Process PowerToys -ErrorAction SilentlyContinue
if (Test-ChocoPackage 'powertoys') {
    Warn "PowerToys is installed and PowerToys Run also uses Alt + Space (same as Flow Launcher)"
    $answer = Read-Answer "    Uninstall PowerToys? It comes back if you run uninstall.ps1 [y/N]"
    Write-Log INFO "Uninstall PowerToys? answer: '$answer'"
    if ($answer -match '^(y|yes|s|sim)$') {
        $powerToys | Stop-Process -Force -ErrorAction SilentlyContinue
        choco uninstall powertoys -y --no-progress 2>&1 | ForEach-Object {
            Write-Host "      $_" -ForegroundColor DarkGray
            Write-Log DEBUG "choco: $_"
        }
        if ($LASTEXITCODE -eq 0) {
            $state.removed_packages += 'powertoys'
            Save-State $state
            Ok "PowerToys uninstalled"
        }
        else {
            Warn "Could not uninstall PowerToys"
        }
    }
    else {
        Warn "Keeping PowerToys: disable PowerToys Run in its settings to free Alt + Space"
    }
}
elseif ($powerToys) {
    # Installed some other way (winget, Store, installer): don't touch it, just warn
    Warn "PowerToys is running. Disable PowerToys Run in its settings to free Alt + Space"
}
else {
    Ok "No conflicts found"
}

# --- 2. Packages -----------------------------------------------------------
Step "Packages"
foreach ($p in $RicePackages) {
    if (Test-ChocoPackage $p) {
        # Already there: leave it alone, and never mark it as ours
        Ok "$p (already installed, skipping)"
        continue
    }

    # Show choco's output in gray and keep every line in the log
    choco install $p -y --no-progress 2>&1 | ForEach-Object {
        Write-Host "      $_" -ForegroundColor DarkGray
        Write-Log DEBUG "choco: $_"
    }
    if ($LASTEXITCODE -eq 0) {
        $state.packages += $p
        Save-State $state          # saved after each package, so a crash mid-way is still tracked
        Ok $p
    }
    else {
        Warn "Failed: $p (run 'choco search $p' to check the package name)"
    }
}

# --- 3. cute-borders (no Chocolatey package) -------------------------------
Step "cute-borders"
if ((Test-Path $CuteBordersDir) -and ($state.components -notcontains 'cute-borders')) {
    Ok "cute-borders was already installed before the rice (leaving it alone)"
}
else {
    try {
        $release = Get-LatestGitHubAsset 'keifufu/cute-borders' '*.exe'
        New-TrackedDirectory $state $CuteBordersDir
        if ($state.components -notcontains 'cute-borders') { Add-Component $state 'cute-borders' }
        $exe = Join-Path $CuteBordersDir 'cute-borders.exe'
        Get-Process cute-borders -ErrorAction SilentlyContinue | Stop-Process -Force   # file is locked while running
        Invoke-WebRequest $release.Url -OutFile $exe -UseBasicParsing

        Add-TrackedStartupShortcut $state 'cute-borders' $exe
        Start-Process $exe
        Ok "cute-borders $($release.Tag) installed to $CuteBordersDir"
    }
    catch {
        Warn "Could not download cute-borders: $($_.Exception.Message)"
    }
}

# --- 4. Configs ------------------------------------------------------------
Step "Copying configs"
foreach ($c in $Configs) {
    $src = Join-Path $Root $c.From
    if (-not (Test-Path $src)) { Warn "Not found yet: $($c.From) (skipping)"; continue }
    New-TrackedDirectory $state (Split-Path $c.To)

    if (-not (Test-Path $c.To)) {
        Register-NewFile $state $c.To                     # didn't exist: uninstall deletes it
    }
    elseif (($state.created_paths -notcontains $c.To) -and -not (Test-Path "$($c.To).bak")) {
        # Your own file: back it up once, uninstall puts it back
        Copy-Item $c.To "$($c.To).bak" -Force
        Write-Log INFO "Backup: $($c.To).bak"
    }
    Copy-Item $src $c.To -Force
    Ok "$($c.From) -> $($c.To)"
}

# --- 5. Adapt YASB to the monitors -----------------------------------------
# config.yaml has two bars with placeholder screens: '__FULL_BAR__' and '__COMPACT_BAR__'.
# The full bar goes to landscape screens and the compact bar to portrait ones.
# YASB understands 'primary' (main screen) and '*' (every screen without a bar yet),
# so we only need to know whether the primary screen is landscape or portrait.
Step "Detecting monitors"
$yasbConfig = "$env:USERPROFILE\.config\yasb\config.yaml"
if (Test-Path $yasbConfig) {
    Add-Type -AssemblyName System.Windows.Forms
    $screens = [System.Windows.Forms.Screen]::AllScreens
    foreach ($s in $screens) {
        $orientation = if ($s.Bounds.Height -gt $s.Bounds.Width) { 'portrait' } else { 'landscape' }
        $tag = if ($s.Primary) { ' (primary)' } else { '' }
        Ok "$($s.DeviceName): $($s.Bounds.Width)x$($s.Bounds.Height) $orientation$tag"
    }

    $primary = $screens | Where-Object { $_.Primary }
    if ($primary.Bounds.Height -gt $primary.Bounds.Width) {
        $fullBar = '*'; $compactBar = 'primary'
    }
    else {
        $fullBar = 'primary'; $compactBar = '*'
    }

    $text = (Get-Content $yasbConfig -Raw -Encoding UTF8) `
        -replace '__FULL_BAR__', $fullBar `
        -replace '__COMPACT_BAR__', $compactBar
    # Write UTF-8 without BOM (Windows PowerShell 5.1 would add one with Set-Content)
    [System.IO.File]::WriteAllText($yasbConfig, $text, $Utf8NoBom)
    Ok "Full bar -> '$fullBar', compact bar -> '$compactBar'"
}
else {
    Warn "YASB config not found, skipping monitor detection"
}

# --- 5.1 LibreHardwareMonitor: CPU temperature for the bar ------------------
# Reading CPU sensors needs admin rights, so LHM starts elevated from a scheduled
# task at logon. Its web server (localhost:8085) feeds the YASB cpu_temp widget.
Step "LibreHardwareMonitor (CPU temperature)"
$cpuSensor = $null
$lhmExe = Find-LhmExe
if ($lhmExe) {
    try {
        # LHM rewrites its config when it closes, so stop it before editing
        Get-Process LibreHardwareMonitor -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep -Milliseconds 500

        $lhmConfig = [System.IO.Path]::ChangeExtension($lhmExe, '.config')
        if (Test-Path $lhmConfig) {
            if (($state.created_paths -notcontains $lhmConfig) -and -not (Test-Path "$lhmConfig.bak")) {
                Copy-Item $lhmConfig "$lhmConfig.bak"
                Write-Log INFO "Backup: $lhmConfig.bak"
            }
            [xml]$xml = Get-Content $lhmConfig -Raw -Encoding UTF8
        }
        else {
            Register-NewFile $state $lhmConfig
            [xml]$xml = '<?xml version="1.0" encoding="utf-8"?><configuration><appSettings /></configuration>'
        }
        $appSettings = $xml.SelectSingleNode('/configuration/appSettings')
        if (-not $appSettings) { $appSettings = $xml.DocumentElement.AppendChild($xml.CreateElement('appSettings')) }
        $wanted = [ordered]@{
            runWebServerMenuItem = 'true'       # web server on
            listenerPort         = "$LhmPort"
            startMinMenuItem     = 'true'       # start minimized...
            minTrayMenuItem      = 'true'       # ...to the tray
            minCloseMenuItem     = 'true'       # closing the window keeps it running
        }
        foreach ($key in $wanted.Keys) {
            $node = $appSettings.SelectSingleNode("add[@key='$key']")
            if (-not $node) {
                $node = $appSettings.AppendChild($xml.CreateElement('add'))
                $node.SetAttribute('key', $key)
            }
            $node.SetAttribute('value', $wanted[$key])
        }
        $xml.Save($lhmConfig)
        Ok "Web server on port $LhmPort, starts minimized to the tray"

        if (-not (Get-ScheduledTask -TaskName $LhmTaskName -ErrorAction SilentlyContinue)) {
            $user      = "$env:USERDOMAIN\$env:USERNAME"
            $action    = New-ScheduledTaskAction -Execute $lhmExe
            $trigger   = New-ScheduledTaskTrigger -AtLogOn -User $user
            $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
            $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero)
            Register-ScheduledTask -TaskName $LhmTaskName -Action $action -Trigger $trigger -Principal $principal `
                -Settings $settings -Description 'Catppuccin rice: CPU temperature for YASB' | Out-Null
            Add-Component $state 'lhm-autostart'
            Ok "Starts with Windows (scheduled task '$LhmTaskName', as admin)"
        }
        Start-Process $lhmExe

        # Find the CPU temperature sensor in data.json (the web server takes a few seconds to start)
        $data = $null
        for ($i = 0; $i -lt 30 -and -not $data; $i++) {
            Start-Sleep -Seconds 1
            try { $data = Invoke-RestMethod "http://localhost:$LhmPort/data.json" -TimeoutSec 2 } catch { }
        }
        if ($data) {
            $temps = @()
            $stack = New-Object System.Collections.Stack
            $stack.Push($data)
            while ($stack.Count -gt 0) {
                $node = $stack.Pop()
                if ($node.SensorId -match '^/(amdcpu|intelcpu)/\d+/temperature/') { $temps += $node }
                foreach ($child in @($node.Children)) { if ($child) { $stack.Push($child) } }
            }
            # Ryzen: "Core (Tctl/Tdie)"; Intel: "CPU Package"; otherwise the first CPU temperature
            $best = @($temps | Where-Object { $_.Text -match 'Tctl' }) +
                    @($temps | Where-Object { $_.Text -match 'Package' }) +
                    @($temps) | Select-Object -First 1
            if ($best) {
                $cpuSensor = $best.SensorId
                Ok "CPU temperature sensor: $($best.Text) ($cpuSensor)"
            }
            else {
                Warn "No CPU temperature sensor yet. If LibreHardwareMonitor asks to install the PawnIO driver, accept it and run the installer again."
            }
        }
        else {
            Warn "LibreHardwareMonitor's web server did not answer on port $LhmPort"
        }
    }
    catch {
        Warn "Could not set up LibreHardwareMonitor: $($_.Exception.Message)"
    }
}
else {
    Warn "LibreHardwareMonitor.exe not found, the CPU temperature will show N/A"
}

if (Test-Path $yasbConfig) {
    if (-not $cpuSensor) {
        # Best guess, so the widget still works once the sensor shows up
        $isAmd = (Get-CimInstance Win32_Processor | Select-Object -First 1).Manufacturer -match 'AMD'
        $cpuSensor = if ($isAmd) { '/amdcpu/0/temperature/2' } else { '/intelcpu/0/temperature/0' }
        Write-Log INFO "Using fallback CPU sensor $cpuSensor"
    }
    $text = (Get-Content $yasbConfig -Raw -Encoding UTF8) -replace '__CPU_TEMP_SENSOR__', $cpuSensor
    [System.IO.File]::WriteAllText($yasbConfig, $text, $Utf8NoBom)
}

# --- 5.2 Dock: the Windows taskbar becomes a small floating dock ------------
# Windhawk's "Windows 11 Taskbar Styler" mod with the DockLike theme, the Start
# button and the tray hidden (the YASB bar has those). Styles: windhawk\taskbar-styler.json
# Windhawk compiles mods itself, so installing the mod takes one click in its window;
# the settings are then written to the registry the same way the Windhawk UI does.
Step "Dock (Windhawk Taskbar Styler)"
$modKey = Join-Path $WindhawkModsKey $TaskbarStylerId
$stylerBackup = Join-Path $Root 'taskbar-styler-settings.bak.reg'
try {
    # Only the apps stay in the dock: no search box, no Task view, no Widgets, centered
    $advanced = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    Set-TrackedRegistryValue $state 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 0
    Set-TrackedRegistryValue $state $advanced 'ShowTaskViewButton' 0
    Set-TrackedRegistryValue $state $advanced 'TaskbarAl' 1
    try {
        Set-TrackedRegistryValue $state $advanced 'TaskbarDa' 0
    }
    catch {
        # Newer Windows builds lock this value
        Warn "Could not hide the Widgets button: turn it off in Settings > Personalization > Taskbar"
    }
    Ok "Search box, Task view and Widgets hidden; icons centered"

    $windhawkExe = Join-Path $env:ProgramFiles 'Windhawk\windhawk.exe'
    if (-not (Test-Path $modKey) -and (Test-Path $windhawkExe)) {
        Write-Host ""
        Write-Host "    Windhawk needs one click from you to install the dock mod:" -ForegroundColor Cyan
        Write-Host "      1. In the Windhawk window, click 'Explore'"
        Write-Host "      2. Search for 'Windows 11 Taskbar Styler' and open it"
        Write-Host "      3. Click 'Install', then 'Accept Risk and Install'"
        Start-Process $windhawkExe
        do {
            $answer = Read-Answer "    Press Enter when it is installed (or type 'skip')"
            Write-Log INFO "Taskbar Styler prompt answer: '$answer'"
            if ($answer -match '^skip$') { break }
            if (-not (Test-Path $modKey)) { Write-Host "    Not installed yet." -ForegroundColor Yellow }
        } until (Test-Path $modKey)
        if (Test-Path $modKey) { Add-Component $state 'taskbar-styler' }
    }

    if (Test-Path $modKey) {
        if (($state.components -notcontains 'taskbar-styler') -and -not (Test-Path $stylerBackup)) {
            # You had the mod before the rice: keep your settings so uninstall can bring them back
            & reg.exe export "HKLM\SOFTWARE\Windhawk\Engine\Mods\$TaskbarStylerId\Settings" $stylerBackup /y | Out-Null
            if ($LASTEXITCODE -eq 0) { Write-Log INFO "Backup: $stylerBackup" }
        }
        $styles = Get-Content $TaskbarStylerConfig -Raw -Encoding UTF8 | ConvertFrom-Json
        $count = Set-WindhawkModSettings $TaskbarStylerId $styles
        Ok "Dock style applied (theme '$($styles.theme)', $count settings)"
    }
    else {
        Warn "Taskbar Styler not installed: the taskbar keeps the Windows look (run the installer again to retry)"
    }

    # Explorer restarts by itself and loads the new taskbar settings
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Ok "Explorer restarted"
}
catch {
    Warn "Could not set up the dock: $($_.Exception.Message)"
}

# --- 5.3 Flow Launcher: Catppuccin Mocha theme -------------------------------
# Official port: https://github.com/catppuccin/flow-launcher
Step "Flow Launcher theme"
try {
    # Flow rewrites Settings.json when it closes, so stop it before editing
    Get-Process Flow.Launcher -ErrorAction SilentlyContinue | Stop-Process -Force

    New-TrackedDirectory $state (Split-Path $FlowThemeFile)
    Register-NewFile $state $FlowThemeFile
    Invoke-WebRequest $FlowThemeUrl -OutFile $FlowThemeFile
    Ok "Theme downloaded to $FlowThemeFile"

    New-TrackedDirectory $state (Split-Path $FlowSettings)
    if (Test-Path $FlowSettings) {
        if (($state.created_paths -notcontains $FlowSettings) -and -not (Test-Path "$FlowSettings.bak")) {
            Copy-Item $FlowSettings "$FlowSettings.bak"
            Write-Log INFO "Backup: $FlowSettings.bak"
        }
        $settings = Get-Content $FlowSettings -Raw -Encoding UTF8 | ConvertFrom-Json
        $settings | Add-Member -NotePropertyName Theme -NotePropertyValue $FlowThemeName -Force
    }
    else {
        # First run: Flow fills in every other setting with its defaults
        Register-NewFile $state $FlowSettings
        $settings = [PSCustomObject]@{ Theme = $FlowThemeName }
    }
    [System.IO.File]::WriteAllText($FlowSettings, ($settings | ConvertTo-Json -Depth 32), $Utf8NoBom)
    Ok "Theme set to '$FlowThemeName'"

    $flowExe = Find-FlowExe
    if ($flowExe) {
        Start-Process $flowExe
        Add-TrackedStartupShortcut $state 'flow-launcher' $flowExe
        Ok "Flow Launcher started and set to start with Windows (Alt + Space)"
    }
    else {
        Warn "Flow.Launcher.exe not found. Open Flow Launcher from the Start menu."
    }
}
catch {
    Warn "Could not set up the Flow Launcher theme: $($_.Exception.Message)"
}

# --- 5.4 Win key opens Flow Launcher (AutoHotkey) ---------------------------
# Tapping Win alone opens Flow instead of the Start menu; Win + other keys still work.
# Script: ahk\win-launcher.ahk (copied with the other configs)
Step "Win key -> Flow Launcher"
$ahkExe = Find-AhkExe
if ($ahkExe -and (Test-Path $AhkScript)) {
    Add-TrackedStartupShortcut $state 'win-launcher' $ahkExe "`"$AhkScript`""
    Start-Process $ahkExe -ArgumentList "`"$AhkScript`""
    Ok "Tap the Win key to open Flow Launcher (Win + E, Win + D, ... work as usual)"
}
else {
    Warn "AutoHotkey or $AhkScript not found: Flow Launcher stays on Alt + Space"
}

# --- 6. Start YASB ---------------------------------------------------------
Step "Starting YASB"
$yasbExe = Find-YasbExe
if ($yasbExe) {
    Get-Process yasb -ErrorAction SilentlyContinue | Stop-Process -Force   # restart to load the new config
    Start-Process $yasbExe
    Add-TrackedStartupShortcut $state 'yasb' $yasbExe
    Ok "YASB started and set to start with Windows ($yasbExe)"
}
else {
    Warn "yasb.exe not found. Open YASB from the Start menu."
}

# --- 7. Manual steps -------------------------------------------------------
Step "Manual steps left"
Write-Host "    - Weather: click the weather icon in the bar and search your city once"
Write-Host "    - Notifications: Settings > Privacy & security > Notifications > let apps access your notifications"
Write-Host "    - If LibreHardwareMonitor asks to install the PawnIO driver, accept it (needed for the CPU temperature)"
Write-Host "    - Windows Terminal: apply the theme from the 'terminal\' folder"
Write-Host "    - Restart (or sign out) so the font loads everywhere"
Write-Host "    - Every change was recorded in state.json: keep it, uninstall.ps1 needs it" -ForegroundColor DarkGray

Write-RunSummary
