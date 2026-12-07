; ============================================================
;  Catppuccin Mocha rice - Win key opens Flow Launcher
;  Tap the Windows key alone: Flow Launcher opens (Alt + Space)
;  instead of the Start menu / Windows search.
;  Win + any other key (Win+E, Win+D, Win+Shift+S, Win+1, ...) works as usual.
;  Installed and started by install.ps1, removed by uninstall.ps1.
; ============================================================
#Requires AutoHotkey v2.0
#SingleInstance Force

; While Win is held, send a "masking" key that does nothing (vkE8 is unassigned).
; Windows then sees Win as part of a shortcut and does not open the Start menu.
~LWin::Send "{Blind}{vkE8}"
~RWin::Send "{Blind}{vkE8}"

; On release: if no other key was pressed since Win went down, open Flow Launcher.
; A_PriorKey ignores keys sent by scripts, so the masking key does not count.
~LWin Up::OpenLauncher("LWin")
~RWin Up::OpenLauncher("RWin")

OpenLauncher(key) {
    if (A_PriorKey = key)
        Send "!{Space}"            ; Flow Launcher hotkey (Alt + Space)
}
