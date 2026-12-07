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
    $answer = Read-Host "    Uninstall PowerToys? It comes back if you run uninstall.ps1 [y/N]"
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
        $release = Invoke-RestMethod 'https://api.github.com/repos/keifufu/cute-borders/releases/latest'
        $asset = $release.assets | Where-Object { $_.name -like '*.exe' } | Select-Object -First 1
        New-TrackedDirectory $state $CuteBordersDir
        if ($state.components -notcontains 'cute-borders') { Add-Component $state 'cute-borders' }
        $exe = Join-Path $CuteBordersDir 'cute-borders.exe'
        Get-Process cute-borders -ErrorAction SilentlyContinue | Stop-Process -Force   # file is locked while running
        Invoke-WebRequest $asset.browser_download_url -OutFile $exe

        $lnk = Join-Path $StartupDir 'cute-borders.lnk'
        Register-NewFile $state $lnk
        New-StartupShortcut 'cute-borders' $exe
        Start-Process $exe
        Ok "cute-borders $($release.tag_name) installed to $CuteBordersDir"
    }
    catch {
        Warn "Could not download cute-borders: $($_.Exception.Message)"
    }
}

# --- 3.1 Thide: hides the Windows taskbar for good (no Chocolatey package) --
# To get the taskbar back: .\uninstall.ps1  (or: thide stop; thide disable-autostart)
Step "Thide (hide the Windows taskbar)"
if ((Test-Path $ThideDir) -and ($state.components -notcontains 'thide')) {
    Ok "Thide was already installed before the rice (leaving it alone)"
}
else {
    try {
        $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
        $release = Invoke-RestMethod 'https://api.github.com/repos/amnweb/thide/releases/latest'
        $asset = $release.assets | Where-Object { $_.name -like "*$arch-portable.zip" } | Select-Object -First 1
        $zip = Join-Path $env:TEMP $asset.name
        Invoke-WebRequest $asset.browser_download_url -OutFile $zip
        New-TrackedDirectory $state $ThideDir
        if ($state.components -notcontains 'thide') { Add-Component $state 'thide' }
        Get-Process thide -ErrorAction SilentlyContinue | Stop-Process -Force   # files are locked while running
        Expand-Archive $zip -DestinationPath $ThideDir -Force
        Remove-Item $zip

        $exe = Get-ChildItem $ThideDir -Filter 'thide.exe' -Recurse | Select-Object -First 1 -ExpandProperty FullName
        Start-Process $exe -ArgumentList 'start' -WindowStyle Hidden
        Start-Process $exe -ArgumentList 'enable-autostart' -WindowStyle Hidden -Wait
        Ok "Thide $($release.tag_name) installed to $ThideDir (taskbar hidden, starts with Windows)"
    }
    catch {
        Warn "Could not install Thide: $($_.Exception.Message)"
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

# --- 5.1 Flow Launcher: Catppuccin Mocha theme -------------------------------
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
        Ok "Flow Launcher started (Alt + Space)"
    }
    else {
        Warn "Flow.Launcher.exe not found. Open Flow Launcher from the Start menu."
    }
}
catch {
    Warn "Could not set up the Flow Launcher theme: $($_.Exception.Message)"
}

# --- 6. Start YASB ---------------------------------------------------------
Step "Starting YASB"
$yasbExe = Find-YasbExe
if ($yasbExe) {
    Get-Process yasb -ErrorAction SilentlyContinue | Stop-Process -Force   # restart to load the new config
    Start-Process $yasbExe
    $lnk = Join-Path $StartupDir 'yasb.lnk'
    if (-not (Test-Path $lnk)) {
        Register-NewFile $state $lnk
        if ($state.components -notcontains 'yasb-autostart') { Add-Component $state 'yasb-autostart' }
        New-StartupShortcut 'yasb' $yasbExe
    }
    Ok "YASB started and set to start with Windows ($yasbExe)"
}
else {
    Warn "yasb.exe not found. Open YASB from the Start menu."
}

# --- 7. Manual steps -------------------------------------------------------
Step "Manual steps left"
Write-Host "    - Windhawk: install the mods and paste the styles from the 'windhawk\' folder"
Write-Host "    - Windows Terminal: apply the theme from the 'terminal\' folder"
Write-Host "    - Restart (or sign out) so the font loads everywhere"
Write-Host "    - Every change was recorded in state.json: keep it, uninstall.ps1 needs it" -ForegroundColor DarkGray

Write-RunSummary
