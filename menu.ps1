# ============================================================
#  Catppuccin Mocha rice - menu
#  Opened by win11-catppuccin-tui.exe (or run it directly as administrator):
#    Set-ExecutionPolicy Bypass -Scope Process -Force; .\menu.ps1
#
#  🔥 Build a minimalist Catppuccin Mocha rice for Windows 11! 🚀
#  ⚡ Developed By: Lucas Amorim (AKA: Kakaroto)
#  📧 Email: lucas.ala1999@gmail.com
#  🐙 GitHub: https://github.com/lucaslima18
#  🔗 LinkedIn: https://www.linkedin.com/in/lucas-amorim-b09691173/
# ============================================================

$Root = $PSScriptRoot
. (Join-Path $Root 'lib\banner.ps1')

# Catppuccin Mocha
$C = @{
    Mauve    = '#cba6f7'
    Lavender = '#b4befe'
    Green    = '#a6e3a1'
    Red      = '#f38ba8'
    Peach    = '#fab387'
    Yellow   = '#f9e2af'
    Text     = '#cdd6f4'
    Subtext0 = '#a6adc8'
    Overlay0 = '#6c7086'
    Surface1 = '#45475a'
}

$Host.UI.RawUI.WindowTitle = 'Catppuccin Mocha Rice'

# Runs a script in its own PowerShell process, in this same window
function Invoke-RiceScript($name, $arguments = @()) {
    $path = Join-Path $Root $name
    & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File $path @arguments
    Write-Host ""
    Write-Color "  Press any key to go back to the menu..." $C.Overlay0
    [void][Console]::ReadKey($true)
}

function Show-Option($key, $label, $hint, $color) {
    Write-Color "    [" $C.Surface1
    Write-Color $key $color
    Write-Color "]  " $C.Surface1
    Write-Color $label $C.Text
    if ($hint) { Write-Color "  $hint" $C.Overlay0 }
    Write-Host ""
}

function Show-Menu {
    Clear-Host
    Show-Logo

    # Status line, based on what install.ps1 recorded
    $stateFile = Join-Path $Root 'state.json'
    Write-Color "    Status: " $C.Subtext0
    if (Test-Path $stateFile) {
        Write-Color "installed" $C.Green -NewLine
    } else {
        Write-Color "not installed (or installed before state.json existed)" $C.Peach -NewLine
    }
    Write-Host ""

    Show-Option '1' 'Install'   'apply the rice'                            $C.Green
    Show-Option '2' 'Uninstall' 'put Windows back the way it was before'    $C.Red
    Show-Option '0' 'Exit'      ''                                          $C.Overlay0
    Write-Host ""
    Write-Color "    > " $C.Mauve
}

while ($true) {
    Show-Menu
    $key = [Console]::ReadKey($true).KeyChar
    Write-Color $key $C.Lavender -NewLine
    Write-Host ""

    switch ($key) {
        '1' { Invoke-RiceScript 'install.ps1' }
        '2' {
            $args2 = @()
            if (-not (Test-Path (Join-Path $Root 'state.json'))) {
                # Machines set up before state.json existed need -AllPackages
                Write-Color "    No state.json found. Uninstall every rice package anyway? [y/N] " $C.Yellow
                $answer = Read-Host
                if ($answer -match '^(y|yes|s|sim)$') { $args2 = @('-AllPackages') }
            }
            Invoke-RiceScript 'uninstall.ps1' $args2
        }
        '0' {
            Write-Color "    Bye!" $C.Mauve -NewLine
            Start-Sleep -Milliseconds 600
            exit 0
        }
        default {
            Write-Color "    Invalid option: choose 1, 2 or 0" $C.Red -NewLine
            Start-Sleep -Seconds 1
        }
    }
}
