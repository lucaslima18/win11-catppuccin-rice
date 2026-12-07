# ============================================================
#  Banner and color helpers, shared by menu.ps1, install.ps1 and uninstall.ps1.
#  Kept apart from common.ps1 so the menu can show the logo without
#  starting a log file.
# ============================================================

# Writes text in a Catppuccin hex color (24-bit ANSI), with no newline unless -NewLine
function Write-Color {
    param([string]$Text, [string]$Hex = '#cdd6f4', [switch]$NewLine)
    $esc = [char]27
    $h = $Hex.TrimStart('#')
    $r = [Convert]::ToInt32($h.Substring(0, 2), 16)
    $g = [Convert]::ToInt32($h.Substring(2, 2), 16)
    $b = [Convert]::ToInt32($h.Substring(4, 2), 16)
    Write-Host "$esc[38;2;${r};${g};${b}m$Text$esc[0m" -NoNewline:(-not $NewLine)
}

# --- Banner ----------------------------------------------------------------
function Show-Logo {
    # Box-drawing characters need UTF-8 output (Windows PowerShell 5.1 defaults to the OEM code page)
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    if ($env:RICE_UI) { return }   # win11-catppuccin.exe draws its own logo
    $esc = [char]27

    # Each row is drawn in a Catppuccin Mocha color, giving a top-to-bottom gradient
    $logo = @(
        @('#cba6f7', ' ██████╗ █████╗ ████████╗██████╗ ██████╗ ██╗   ██╗ ██████╗ ██████╗██╗███╗   ██╗'),
        @('#b4befe', '██╔════╝██╔══██╗╚══██╔══╝██╔══██╗██╔══██╗██║   ██║██╔════╝██╔════╝██║████╗  ██║'),
        @('#89b4fa', '██║     ███████║   ██║   ██████╔╝██████╔╝██║   ██║██║     ██║     ██║██╔██╗ ██║'),
        @('#74c7ec', '██║     ██╔══██║   ██║   ██╔═══╝ ██╔═══╝ ██║   ██║██║     ██║     ██║██║╚██╗██║'),
        @('#89dceb', '╚██████╗██║  ██║   ██║   ██║     ██║     ╚██████╔╝╚██████╗╚██████╗██║██║ ╚████║'),
        @('#94e2d5', ' ╚═════╝╚═╝  ╚═╝   ╚═╝   ╚═╝     ╚═╝      ╚═════╝  ╚═════╝ ╚═════╝╚═╝╚═╝  ╚═══╝'),
        @('#f5c2e7', '███╗   ███╗ ██████╗  ██████╗██╗  ██╗ █████╗   ██████╗ ██╗ ██████╗███████╗'),
        @('#f38ba8', '████╗ ████║██╔═══██╗██╔════╝██║  ██║██╔══██╗  ██╔══██╗██║██╔════╝██╔════╝'),
        @('#eba0ac', '██╔████╔██║██║   ██║██║     ███████║███████║  ██████╔╝██║██║     █████╗'),
        @('#fab387', '██║╚██╔╝██║██║   ██║██║     ██╔══██║██╔══██║  ██╔══██╗██║██║     ██╔══╝'),
        @('#f9e2af', '██║ ╚═╝ ██║╚██████╔╝╚██████╗██║  ██║██║  ██║  ██║  ██║██║╚██████╗███████╗'),
        @('#a6e3a1', '╚═╝     ╚═╝ ╚═════╝  ╚═════╝╚═╝  ╚═╝╚═╝  ╚═╝  ╚═╝  ╚═╝╚═╝ ╚═════╝╚══════╝')
    )

    Write-Host ""
    foreach ($row in $logo) {
        $hex = $row[0].TrimStart('#')
        $r = [Convert]::ToInt32($hex.Substring(0, 2), 16)
        $g = [Convert]::ToInt32($hex.Substring(2, 2), 16)
        $b = [Convert]::ToInt32($hex.Substring(4, 2), 16)
        Write-Host "$esc[38;2;${r};${g};${b}m$($row[1])$esc[0m"
    }
    Write-Host ""
    Show-Credits
    Write-Host "`n"
}

# Writes styled text: hex color plus optional bold / italic (ANSI escape codes)
function Write-Styled {
    param([string]$Text, [string]$Hex = '#cdd6f4', [switch]$Bold, [switch]$Italic, [switch]$NewLine)
    $esc   = [char]27
    $h     = $Hex.TrimStart('#')
    $style = "38;2;$([Convert]::ToInt32($h.Substring(0, 2), 16));$([Convert]::ToInt32($h.Substring(2, 2), 16));$([Convert]::ToInt32($h.Substring(4, 2), 16))"
    if ($Bold)   { $style = "1;$style" }
    if ($Italic) { $style = "3;$style" }
    Write-Host "$esc[${style}m$Text$esc[0m" -NoNewline:(-not $NewLine)
}

# Author info shown under the logo (Catppuccin Mocha: lavender, subtext0, sapphire)
function Show-Credits {
    $label = '#a6adc8'   # subtext0
    $link  = '#74c7ec'   # sapphire

    Write-Styled "    🔥 Build a minimalist Catppuccin Mocha rice for Windows 11! 🚀" '#b4befe' -Bold -Italic -NewLine
    Write-Host ""

    Write-Styled "    ⚡ " ; Write-Styled "Developed By: " $label -Bold
    Write-Styled "Lucas Amorim (AKA: Kakaroto)" -Italic -NewLine

    Write-Styled "    📧 " ; Write-Styled "Email: " $label -Bold
    Write-Styled "lucas.ala1999@gmail.com" -Italic -NewLine

    Write-Styled "    🐙 " ; Write-Styled "GitHub: " $label -Bold
    Write-Styled "https://github.com/lucaslima18" $link -Italic -NewLine

    Write-Styled "    🔗 " ; Write-Styled "LinkedIn: " $label -Bold
    Write-Styled "https://www.linkedin.com/in/lucas-amorim-b09691173/" $link -Italic -NewLine
}
