# ============================================================
#  Catppuccin Mocha rice - uninstaller
#  Puts the machine back the way it was before install.ps1,
#  using what install.ps1 recorded in state.json:
#    - brings the normal Windows taskbar back (dock style, search box, Task view)
#    - removes only what the rice added (cute-borders, the Win key launcher,
#      LibreHardwareMonitor's startup task, autostart entries; Thide from older versions)
#    - restores your original config files from the .bak backups
#      and deletes the files and folders the rice created
#    - uninstalls only the Chocolatey packages the rice installed
#      (packages you already had are kept)
#    - reinstalls packages the rice removed (e.g. PowerToys)
#    - removes Chocolatey itself if the rice installed it
#
#  🔥 Build a minimalist Catppuccin Mocha rice for Windows 11! 🚀
#  ⚡ Developed By: Lucas Amorim (AKA: Kakaroto)
#  📧 Email: lucas.ala1999@gmail.com
#  🐙 GitHub: https://github.com/lucaslima18
#  🔗 LinkedIn: https://www.linkedin.com/in/lucas-amorim-b09691173/
#
#  Run from a PowerShell window opened as ADMINISTRATOR:
#    Set-ExecutionPolicy Bypass -Scope Process -Force; .\uninstall.ps1
#  Options:
#    -KeepPackages   undo the rice but keep every program installed
#    -AllPackages    uninstall every rice package, even without state.json
#                    (for machines set up before state.json existed)
#    -Force          don't ask for confirmation
# ============================================================

param(
    [switch]$KeepPackages,
    [switch]$AllPackages,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$ScriptName = 'uninstall.ps1'
. (Join-Path $Root 'lib\common.ps1')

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
Write-Log INFO "Options: KeepPackages=$KeepPackages AllPackages=$AllPackages Force=$Force"

# --- 0. Require admin and confirm ------------------------------------------
Assert-Admin

$state = Get-State
if ($AllPackages) {
    # Only the rice packages that are actually installed
    $state.packages = @($RicePackages | Where-Object { Test-ChocoPackage $_ })
}
Write-Log INFO "State: $((Get-Content $StateFile -Raw -ErrorAction SilentlyContinue) -replace '\s+', ' ')"

if (-not (Test-Path $StateFile) -and -not $AllPackages) {
    Warn "state.json not found: only the rice's own files can be cleaned up."
    Warn "If the rice was installed before state.json existed, run again with -AllPackages."
}

if (-not $Force) {
    Write-Host "`nThis will put the machine back the way it was before the rice:" -ForegroundColor Yellow
    Write-Host "    - bring back the normal Windows taskbar (no dock style, search box and Task view back)"
    if ($state.components.Count -gt 0) { Write-Host "    - remove: $($state.components -join ', ')" }
    Write-Host "    - restore your original config files and delete the ones the rice created"
    if ($KeepPackages) {
        Write-Host "    - keep every program installed (-KeepPackages)"
    }
    else {
        if ($state.packages.Count -gt 0) { Write-Host "    - uninstall: $($state.packages -join ', ')" }
        if ($state.removed_packages.Count -gt 0) { Write-Host "    - reinstall: $($state.removed_packages -join ', ')" }
        if ($state.chocolatey_installed) { Write-Host "    - remove Chocolatey (the rice installed it)" }
    }
    $answer = Read-Answer "`nContinue? [y/N]"
    if ($answer -notmatch '^(y|yes|s|sim)$') {
        Write-Log INFO "Cancelled by the user"
        Write-Host "Cancelled." -ForegroundColor DarkGray
        exit 0
    }
}
Write-Log INFO "Confirmed"

# --- 1. Taskbar: dock style and registry values back to how they were --------
Step "Taskbar (remove the dock style)"
$modKey = Join-Path $WindhawkModsKey $TaskbarStylerId
$stylerBackup = Join-Path $Root 'taskbar-styler-settings.bak.reg'
if ($state.components -contains 'taskbar-styler') {
    # The rice asked you to install the mod: remove it the way Windhawk does
    foreach ($key in $modKey, "HKLM:\SOFTWARE\Windhawk\Engine\ModsWritable\$TaskbarStylerId") {
        if (Test-Path $key) { Remove-Item $key -Recurse -Force }
    }
    Remove-Item "$env:ProgramData\Windhawk\ModsSource\$TaskbarStylerId.wh.cpp" -Force -ErrorAction SilentlyContinue
    Get-ChildItem "$env:ProgramData\Windhawk\Engine\Mods" -Filter "${TaskbarStylerId}_*.dll" -Recurse -ErrorAction SilentlyContinue |
        Remove-Item -Force -ErrorAction SilentlyContinue
    Ok "Removed the Windhawk Taskbar Styler mod"
}
elseif (Test-Path $stylerBackup) {
    # You had the mod before the rice: your own settings come back
    & reg.exe import $stylerBackup 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $now = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() -band 0x7FFFFFFF)
        New-ItemProperty -Path $modKey -Name 'SettingsChangeTime' -Value $now -PropertyType DWord -Force | Out-Null
        Remove-Item $stylerBackup -Force
        Ok "Restored your own Taskbar Styler settings"
    }
    else {
        Warn "Could not restore your Taskbar Styler settings from $stylerBackup"
    }
}
else {
    Ok "Taskbar Styler: nothing to do"
}

# Registry values the rice changed (search box, Task view, Widgets, alignment), newest first
$records = @($state.registry)
[array]::Reverse($records)
$failed = @()
foreach ($r in $records) {
    try {
        if ($r.existed) {
            Set-ItemProperty -Path $r.path -Name $r.name -Value $r.value -Type $r.type
            Ok "Restored $($r.name) = $($r.value)"
        }
        else {
            Remove-ItemProperty -Path $r.path -Name $r.name -ErrorAction SilentlyContinue
            Ok "Removed $($r.name) (Windows default again)"
        }
    }
    catch {
        Warn "Could not restore $($r.name): $($_.Exception.Message)"
        $failed += $r
    }
}
$state.registry = $failed
Save-State $state
if ($records.Count -gt 0) {
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue   # restarts by itself with the old taskbar
    Ok "Explorer restarted"
}

# --- 1.1 Thide (older versions of the rice hid the taskbar with it) ---------
Step "Thide (legacy)"
$thideExe = Get-ChildItem $ThideDir -Filter 'thide.exe' -Recurse -ErrorAction SilentlyContinue |
Select-Object -First 1 -ExpandProperty FullName
if ($thideExe -and (($state.components -contains 'thide') -or $AllPackages)) {
    Start-Process $thideExe -ArgumentList 'disable-autostart' -WindowStyle Hidden -Wait
    Start-Process $thideExe -ArgumentList 'stop' -WindowStyle Hidden -Wait     # stop restores the taskbar
    Start-Sleep -Seconds 1
    Get-Process thide -ErrorAction SilentlyContinue | Stop-Process -Force
    Remove-Item $ThideDir -Recurse -Force
    Ok "Taskbar restored and Thide removed"
}
elseif ($thideExe) {
    Ok "Thide was there before the rice (leaving it alone)"
}
else {
    Ok "Thide not found (nothing to do)"
}

# --- 2. cute-borders -------------------------------------------------------
Step "cute-borders"
if (($state.components -contains 'cute-borders') -or ($AllPackages -and (Test-Path $CuteBordersDir))) {
    Get-Process cute-borders -ErrorAction SilentlyContinue | Stop-Process -Force
    Remove-Item $CuteBordersDir -Recurse -Force -ErrorAction SilentlyContinue
    Ok "cute-borders stopped and removed (window borders go back to normal)"
}
else {
    Ok "Nothing to do"
}

# --- 2.1 LibreHardwareMonitor startup task ---------------------------------
Step "LibreHardwareMonitor"
if (($state.components -contains 'lhm-autostart') -and (Get-ScheduledTask -TaskName $LhmTaskName -ErrorAction SilentlyContinue)) {
    Unregister-ScheduledTask -TaskName $LhmTaskName -Confirm:$false
    Ok "Removed the startup task '$LhmTaskName'"
}
else {
    Ok "No startup task from the rice"
}

# --- 3. Stop the rice's programs before touching their files ---------------
Step "Stopping YASB, Flow Launcher, LibreHardwareMonitor and the Win key launcher"
Get-Process yasb, Flow.Launcher, LibreHardwareMonitor -ErrorAction SilentlyContinue | Stop-Process -Force
# Only the AutoHotkey instance running the rice's script, not other scripts you may have
Get-CimInstance Win32_Process -Filter "Name LIKE 'AutoHotkey%'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like '*win-launcher.ahk*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Ok "Stopped"

# --- 4. Config files -------------------------------------------------------
Step "Restoring config files"
if ($AllPackages) {
    # No state.json: the rice's own files are the ones with no .bak next to them.
    # Worked out before the backups are moved back, so your originals are never deleted.
    $legacyFiles = @($Configs | ForEach-Object { $_.To } | Where-Object { -not (Test-Path "$_.bak") })
    $legacyFiles += $FlowThemeFile
    $legacyFiles += @('yasb', 'cute-borders', 'flow-launcher', 'win-launcher') | ForEach-Object { Join-Path $StartupDir "$_.lnk" }
}

# Your originals come back from the .bak backups
$backups = @($Configs | ForEach-Object { $_.To }) + $FlowSettings
$lhmExe = Find-LhmExe
if ($lhmExe) { $backups += [System.IO.Path]::ChangeExtension($lhmExe, '.config') }
foreach ($file in $backups) {
    if (Test-Path "$file.bak") {
        Move-Item "$file.bak" $file -Force
        Ok "Restored your original $file"
    }
}

# Files and folders the rice created: files first, then folders (deepest first, only if empty)
$created = @($state.created_paths | Sort-Object { $_.Length } -Descending)
if ($AllPackages) { $created += $legacyFiles }
foreach ($path in $created) {
    if (Test-Path $path -PathType Leaf) {
        Remove-Item $path -Force
        Ok "Removed $path"
    }
}
foreach ($path in $created) {
    if ((Test-Path $path -PathType Container) -and -not (Get-ChildItem $path -Force)) {
        Remove-Item $path -Force
        Ok "Removed empty folder $path"
    }
    elseif (Test-Path $path -PathType Container) {
        Warn "Kept $path (it has files that are not from the rice)"
    }
}

# --- 5. Packages -----------------------------------------------------------
Step "Packages"
$chocoReady = [bool](Get-Command choco -ErrorAction SilentlyContinue)
if ($KeepPackages) {
    Ok "Keeping all programs (-KeepPackages)"
}
elseif (-not $chocoReady -and ($state.packages.Count + $state.removed_packages.Count) -gt 0) {
    Warn "Chocolatey not found, can't change packages: $(($state.packages + $state.removed_packages) -join ', ')"
}
else {
    $installedByRice = @($state.packages)     # what the rice installed, before removing anything

    # Reverse order: things installed last go first
    $remaining = [System.Collections.ArrayList]@($state.packages)
    for ($i = $state.packages.Count - 1; $i -ge 0; $i--) {
        $p = $state.packages[$i]
        if ($p -eq 'powershell-core' -and $PSVersionTable.PSEdition -eq 'Core') {
            # Removing PowerShell 7 while this script runs inside it would break the run
            Warn "Skipping powershell-core: this script is running on PowerShell 7. Run it from Windows PowerShell to remove it."
            continue
        }
        # @() keeps it an array: a one-item array returned by 'if' is unwrapped to a string,
        # and splatting a string passes it one character at a time
        $extra = @(if ($ChocoUninstallArgs.ContainsKey($p)) { $ChocoUninstallArgs[$p] })
        choco uninstall $p -y --no-progress @extra 2>&1 | ForEach-Object {
            Write-Host "      $_" -ForegroundColor DarkGray
            Write-Log DEBUG "choco: $_"
        }
        if ($LASTEXITCODE -eq 0) {
            $remaining.Remove($p)
            Ok "Uninstalled $p"
        }
        else {
            Warn "Failed to uninstall $p (it stays in state.json, run the uninstaller again later)"
        }
    }
    $state.packages = @($remaining)

    # Flow Launcher leaves its settings behind; if the rice installed it, nothing in there is yours
    if (($installedByRice -contains 'flow-launcher') -and -not (Test-ChocoPackage 'flow-launcher') -and (Test-Path $FlowDir)) {
        Remove-Item $FlowDir -Recurse -Force -ErrorAction SilentlyContinue
        Ok "Removed Flow Launcher leftovers ($FlowDir)"
    }

    # Packages the rice removed come back
    $stillRemoved = [System.Collections.ArrayList]@($state.removed_packages)
    foreach ($p in $state.removed_packages) {
        choco install $p -y --no-progress 2>&1 | ForEach-Object {
            Write-Host "      $_" -ForegroundColor DarkGray
            Write-Log DEBUG "choco: $_"
        }
        if ($LASTEXITCODE -eq 0) {
            $stillRemoved.Remove($p)
            Ok "Reinstalled $p"
        }
        else {
            Warn "Failed to reinstall $p (it stays in state.json, run the uninstaller again later)"
        }
    }
    $state.removed_packages = @($stillRemoved)
}

# --- 6. Chocolatey ---------------------------------------------------------
Step "Chocolatey"
if ($state.chocolatey_installed -and -not $KeepPackages) {
    $chocoRoot = if ($env:ChocolateyInstall) { $env:ChocolateyInstall } else { "$env:ProgramData\chocolatey" }
    $others = @(Get-ChildItem (Join-Path $chocoRoot 'lib') -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch '^chocolatey' })
    if ($others.Count -gt 0) {
        # Something was installed with Chocolatey after the rice: removing it would break that
        Warn "Keeping Chocolatey: it still manages $($others.Name -join ', ')"
    }
    else {
        Remove-Item $chocoRoot -Recurse -Force -ErrorAction SilentlyContinue
        foreach ($scope in 'User', 'Machine') {
            foreach ($var in 'ChocolateyInstall', 'ChocolateyLastPathUpdate', 'ChocolateyToolsLocation') {
                [Environment]::SetEnvironmentVariable($var, $null, $scope)
            }
            $path = [Environment]::GetEnvironmentVariable('Path', $scope)
            if ($path) {
                $clean = ($path -split ';' | Where-Object { $_ -and $_ -notmatch 'chocolatey' }) -join ';'
                [Environment]::SetEnvironmentVariable('Path', $clean, $scope)
            }
        }
        $state.chocolatey_installed = $false
        Ok "Chocolatey removed (it was installed by the rice)"
    }
}
else {
    Ok "Chocolatey was already there before the rice (keeping it)"
}

# --- 7. State --------------------------------------------------------------
Step "State"
$pending = $state.packages.Count + $state.removed_packages.Count + [int]$state.chocolatey_installed + @($state.registry).Count
if ($KeepPackages -or $pending -gt 0) {
    # Keep what is still to be undone, so running the uninstaller again finishes the job
    $state.components = @()
    $state.created_paths = @()
    Save-State $state
    Ok "state.json kept with what is still pending"
}
else {
    Remove-Item $StateFile -Force -ErrorAction SilentlyContinue
    Ok "Everything undone, state.json removed"
}

Step "Notes"
Write-Host "    - Sign out (or restart) so everything goes back to normal"

Write-RunSummary
