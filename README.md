<div align="center">

<img src="assets/logo.svg" alt="Catppuccin Mocha Rice" width="100%">

<br>

### 🔥 Build a minimalist Catppuccin Mocha rice for Windows 11! 🚀<br>

⚡ <strong>Developed By:</strong> Lucas Amorim (AKA: Kakaroto)<br>
📧 <strong>Email: lucas.ala1999@gmail.com<br></strong>
🐙 <strong>GitHub: https://github.com/lucaslima18<br></strong>
🔗 <strong>LinkedIn: https://www.linkedin.com/in/lucas-amorim-b09691173/<br></strong>
<br>

<p>
<a href="#manual-steps"><img src="assets/badges/status.svg" alt="status: building in public" height="20"></a>
<a href="https://catppuccin.com/palette/"><img src="assets/badges/theme.svg" alt="theme: catppuccin mocha" height="20"></a>
<a href="#requirements"><img src="assets/badges/platform.svg" alt="platform: windows 11" height="20"></a>
<a href="#uninstall"><img src="assets/badges/uninstall.svg" alt="uninstall: fully reversible" height="20"></a>
<a href="https://github.com/lucaslima18/win11-catppuccin-rice/pulls"><img src="assets/badges/prs.svg" alt="PRs: welcome" height="20"></a>
</p>

<p>
<img src="assets/badges/windows11.svg" alt="Windows 11" height="28">
<img src="assets/badges/powershell.svg" alt="PowerShell 5.1 | 7" height="28">
<img src="assets/badges/chocolatey.svg" alt="Chocolatey" height="28">
<img src="assets/badges/yasb.svg" alt="YASB" height="28">
<img src="assets/badges/flowlauncher.svg" alt="Flow Launcher" height="28">
<img src="assets/badges/windhawk.svg" alt="Windhawk" height="28">
<img src="assets/badges/autohotkey.svg" alt="AutoHotkey" height="28">
<img src="assets/badges/nerdfonts.svg" alt="Nerd Fonts" height="28">
<img src="assets/badges/c.svg" alt="C" height="28">
<img src="assets/badges/csharp.svg" alt="C#" height="28">
<img src="assets/badges/llvm.svg" alt="LLVM" height="28">
</p>

</div>

---

## About

This project turns a stock Windows 11 desktop into a clean, minimal **[Catppuccin Mocha](https://catppuccin.com/palette/)** setup with a single command, and puts everything back the way it was with another.

It was inspired by the *Simple Windows 11 Catppuccin Mocha Rice* post by u/strakerbit on r/desktops. The original dotfiles are no longer online, so every config here was written from scratch.

Highlights:

- **One-click install** from a window (`win11-catppuccin.exe`), a terminal menu (`win11-catppuccin-tui.exe`) or a single PowerShell command
- **Real uninstall**: every change is recorded in `state.json`, and the uninstaller undoes exactly that list
- **Multi-monitor aware**: a full bar on landscape screens, a compact one on portrait screens
- **Logs for every run**, with system-style timestamps
- **Never touches what you already had**: pre-installed programs are skipped, your config files are backed up

## What you get

| Piece | Tool | What it does |
|---|---|---|
| Top bar | [YASB](https://github.com/amnweb/yasb) | Virtual desktops, media, clock with calendar, notifications, a collapsible hardware group (CPU and GPU temperature, disk usage, internet speed), open apps, volume, weather, tray icons and a power menu |
| Dock | [Windhawk](https://windhawk.net/) + *Windows 11 Taskbar Styler* | The Windows taskbar becomes a small floating dock with your pinned and open apps (no Start button, search box or tray) |
| Launcher | [Flow Launcher](https://www.flowlauncher.com/) + [AutoHotkey](https://www.autohotkey.com/) | Rofi-like app launcher on the <kbd>Win</kbd> key (and <kbd>Alt</kbd> + <kbd>Space</kbd>), with the [official Catppuccin theme](https://github.com/catppuccin/flow-launcher) |
| CPU temperature | [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) | Runs in the tray and feeds the CPU temperature to the bar |
| Window borders | [cute-borders](https://github.com/keifufu/cute-borders) | Colored borders around windows |
| Font | [JetBrainsMono Nerd Font](https://www.nerdfonts.com/) | Icons for the bar and the terminal |
| Terminal | PowerShell 7, [Oh My Posh](https://ohmyposh.dev/), [Fastfetch](https://github.com/fastfetch-cli/fastfetch) | Prompt and system info |

Everything is themed with the Catppuccin Mocha palette:

| Base | Surface 0 | Text | Mauve | Lavender | Blue | Teal | Peach | Red |
|---|---|---|---|---|---|---|---|---|
| `#1e1e2e` | `#313244` | `#cdd6f4` | `#cba6f7` | `#b4befe` | `#89b4fa` | `#94e2d5` | `#fab387` | `#f38ba8` |

## Requirements

- Windows 11 (Windows 10 may work, but is not tested)
- An administrator account
- An internet connection

[Chocolatey](https://chocolatey.org/) is installed automatically if it's missing.

## Quick start

### 1. Get the files

```powershell
git clone https://github.com/lucaslima18/win11-catppuccin-rice.git
cd win11-catppuccin-rice
```

Or download the ZIP from GitHub and extract it.

### 2. Run it

There are three ways to run it. They all do exactly the same thing: pick the one you like.

#### Option A: `win11-catppuccin.exe` (window)

A Catppuccin Mocha window with **Install** and **Uninstall** buttons. It shows the script output live, in color, and the script's questions appear as buttons (Yes / No / Continue / Skip).

The `.exe` is about 90 MB (it carries its own Chromium), so it is not stored in git. Download it from the [Releases](https://github.com/lucaslima18/win11-catppuccin-rice/releases) page or [build it](#building-the-launchers), then put it in the project folder, next to `install.ps1`, and double-click it. Windows asks for administrator rights.

#### Option B: `win11-catppuccin-tui.exe` (terminal)

Double-click **`win11-catppuccin-tui.exe`**. Windows asks for administrator rights, then the menu opens:

```
    [1]  Install    apply the rice
    [2]  Uninstall  put Windows back the way it was before
    [0]  Exit
```

Press the number; there's no need to hit Enter.

> [!NOTE]
> The first time you open it, Windows SmartScreen may say *"Windows protected your PC"*, because the `.exe` is not digitally signed. Click **More info → Run anyway**. It only happens once.

> [!IMPORTANT]
> Keep both `.exe` files inside the project folder. They only run the scripts, so they need the other files next to them.

#### Option C: PowerShell scripts

Open **PowerShell as administrator** in the project folder, then allow scripts for this window only:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
```

Then run what you need:

```powershell
.\menu.ps1        # the same menu as the .exe
.\install.ps1     # install directly
.\uninstall.ps1   # uninstall directly
```

During the install, Windhawk opens and asks for one click: **Explore → Windows 11 Taskbar Styler → Install**. Windhawk compiles its mods itself, so this is the only step the script can't do for you. Press Enter in the installer when it's done, and it applies the dock style.

### 3. Finish up

- Sign out or restart once, so the font loads everywhere
- Click the weather icon on the bar and search for your city (no API key needed)
- For the notifications widget, turn on **Settings → Privacy & security → Notifications → Let apps access your notifications**
- If LibreHardwareMonitor asks to install the **PawnIO** driver, accept it: it's what reads the CPU temperature

## Using the desktop

| Shortcut | Action |
|---|---|
| <kbd>Win</kbd> (tap alone) | Flow Launcher (apps, files, web search, calculator) |
| <kbd>Alt</kbd> + <kbd>Space</kbd> | Flow Launcher too |
| <kbd>Win</kbd> + any key | Works as usual (<kbd>Win</kbd> + <kbd>E</kbd>, <kbd>Win</kbd> + <kbd>D</kbd>, <kbd>Win</kbd> + <kbd>Shift</kbd> + <kbd>S</kbd>, …) |
| <kbd>Win</kbd> + <kbd>Ctrl</kbd> + <kbd>←</kbd> / <kbd>→</kbd> | Switch virtual desktops |
| <kbd>Alt</kbd> + <kbd>Tab</kbd> | Switch windows |

On the bar:

- **Desktops**: click to switch, right click to rename or manage
- **Media**: shows what's playing; left click opens the player, middle click plays / pauses
- **Clock**: left click opens the calendar (with Brazilian holidays), right click shows the full date
- **Notifications**: left click opens them, right click opens the Windows notification center
- **Hardware group** (the arrow): shows or hides CPU and GPU temperature, disk usage (`used / total`) and internet speed. Click each one to switch what it shows
- **Weather**: left click opens the forecast card, right click shows min / max
- **Volume**: left click opens the volume menu, right click mutes
- **Tray arrow**: shows the hidden tray icons. <kbd>Alt</kbd> + click an icon to pin it
- **Power**: lock, sign out, sleep, restart, shut down

## How it works

### Install

`install.ps1` runs these steps and logs each one:

1. Installs Chocolatey (if missing)
2. Checks for conflicts: PowerToys Run also uses <kbd>Alt</kbd> + <kbd>Space</kbd>, so it offers to remove it
3. Installs the Chocolatey packages, skipping the ones you already have
4. Downloads cute-borders from its GitHub release
5. Copies the configs, backing up any file it replaces as `.bak`
6. Detects your monitors and assigns the bars
7. Sets up LibreHardwareMonitor (web server, tray, starts with Windows as admin) and finds your CPU temperature sensor
8. Turns the taskbar into a dock: hides the search box, Task view and Widgets, and applies the Taskbar Styler style from `windhawk/taskbar-styler.json`
9. Applies the Catppuccin theme to Flow Launcher and makes the <kbd>Win</kbd> key open it
10. Starts YASB and sets everything to start with Windows

Every change is written to `state.json` as it happens, so even a run that stops halfway can be undone.

### Uninstall

`uninstall.ps1` reads `state.json` and undoes each change in reverse:

| The installer… | The uninstaller… |
|---|---|
| installed Chocolatey | removes it (only if nothing else depends on it) |
| installed packages | uninstalls those only; the ones you already had stay |
| removed PowerToys | reinstalls it |
| styled the taskbar as a dock | removes the Taskbar Styler mod (or restores your own settings if you had it) |
| hid the search box, Task view and Widgets | puts each registry value back the way it was |
| added cute-borders, the <kbd>Win</kbd> key launcher, the LibreHardwareMonitor task and the autostart entries | removes them |
| replaced your config files | restores your originals from the `.bak` files |
| created files and folders | deletes the files, and the folders only if they are empty |

If a step fails, `state.json` keeps only what is still pending, so running the uninstaller again finishes the job.

Options:

| Option | Effect |
|---|---|
| `-KeepPackages` | Undo the look but keep every program installed |
| `-AllPackages` | Remove every rice package even without `state.json` (for setups made before it existed) |
| `-Force` | Don't ask for confirmation |

```powershell
.\uninstall.ps1 -KeepPackages
```

### Multiple monitors

`yasb/config.yaml` defines two bars, and the installer assigns them based on your primary monitor:

- **Full bar** (everything listed above) on landscape screens
- **Compact bar** (desktops, clock and power menu) on portrait screens

It works with one, two or more monitors, and adapts if you change which one is primary. Just run the installer again.

### Logs

Each run writes a log to `logs/`, named `<date>-<run number>.log`:

```
logs/
├── 2026-12-07-1.log
├── 2026-12-07-2.log
└── 2026-12-08-1.log
```

```
2026-12-07 16:03:12.345 [INFO ] Run #2 started (install.ps1)
2026-12-07 16:03:12.351 [INFO ] User: lucas | Machine: DESKTOP-XXXX
2026-12-07 16:03:12.502 [INFO ] ==> Packages
2026-12-07 16:03:15.118 [DEBUG] choco: Installing the following packages:
2026-12-07 16:03:41.774 [OK   ] yasb
2026-12-07 16:04:30.551 [INFO ] Run #2 (install.ps1) finished in 01:18 with 0 warning(s)
```

Levels: `INFO`, `OK`, `WARN`, `ERROR` and `DEBUG` (Chocolatey's own output).

## Manual steps

Some things can't be automated yet:

- **Windhawk**: the *Windows 11 Start Menu Styler* and *Windows 11 Notification Center Styler* mods (not themed yet)
- **Windows Terminal**: apply the [Catppuccin Mocha theme](https://github.com/catppuccin/windows-terminal)

## Project structure

```
win11-catppuccin-rice/
├── win11-catppuccin-tui.exe  # terminal launcher (opens menu.ps1 as administrator)
├── win11-catppuccin.exe  # window launcher, built from gui/ (git-ignored)
├── menu.ps1              # interactive menu
├── install.ps1           # installer
├── uninstall.ps1         # uninstaller
├── build.ps1             # rebuilds win11-catppuccin-tui.exe on Windows (C# compiler that ships with Windows)
├── lib/
│   ├── banner.ps1        # logo, credits and color helpers
│   └── common.ps1        # logging, shared paths and state.json handling
├── yasb/
│   ├── config.yaml       # bars and widgets
│   └── styles.css        # Catppuccin Mocha styles
├── windhawk/
│   └── taskbar-styler.json  # dock style for the Windows 11 Taskbar Styler mod
├── ahk/
│   └── win-launcher.ahk  # Win key opens Flow Launcher
├── gui/                  # the window (Electron)
│   ├── main.js           # runs the scripts and streams their output
│   ├── preload.js        # the small API the page can call
│   ├── renderer/         # page: index.html, styles.css, app.js
│   └── package.json      # Electron and electron-builder settings
├── tools/
│   └── make_badges.py    # regenerates assets/badges
├── launcher/
│   ├── Launcher.cs       # launcher source (C#, used by build.ps1)
│   ├── app.manifest      # asks for administrator rights
│   ├── icon.ico          # app icon
│   └── native/           # launcher source (C), cross-compiled with LLVM
└── assets/
    ├── logo.svg          # README logo
    ├── badges/           # README badges (SVG)
    └── icons/            # icons used by the badges
```

Created on your machine and git-ignored: `state.json`, `logs/` and, if you already used Taskbar Styler, `taskbar-styler-settings.bak.reg`.

## Building the launchers

### The window (`win11-catppuccin.exe`)

Needs [Node.js](https://nodejs.org/) (LTS). From the project folder:

```powershell
cd gui
npm install
npm start          # try it without building (run the terminal as administrator to install)
npm run dist       # builds gui\dist\win11-catppuccin.exe
```

Copy `gui\dist\win11-catppuccin.exe` to the project folder.

### The terminal menu (`win11-catppuccin-tui.exe`)

`win11-catppuccin-tui.exe` is included, but you can rebuild it yourself.

**On Windows**, with the C# compiler that ships with the .NET Framework:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force; .\build.ps1
```

**On Linux**, with LLVM (`clang`, `lld-link`, `llvm-dlltool`, `llvm-rc`):

```sh
./launcher/native/build.sh
```

Both versions behave the same way: they ask for administrator rights and open `menu.ps1` in Windows PowerShell 5.1.

## Troubleshooting

<details>
<summary><b>Bar icons show up as boxes or random characters</b></summary>

The JetBrainsMono Nerd Font is missing. Install it with `choco install nerd-fonts-jetbrainsmono -y`, then restart YASB.
</details>

<details>
<summary><b>The top bar doesn't appear</b></summary>

Open YASB from the Start menu. If it shows an error, check `%USERPROFILE%\.config\yasb\config.yaml` and the latest file in `logs/`.
</details>

<details>
<summary><b>The weather widget is empty</b></summary>

Click it and search for your city: Open-Meteo needs the location once, then saves it.
</details>

<details>
<summary><b>The CPU temperature shows N/A or "LHM off"</b></summary>

LibreHardwareMonitor must be running (it lives in the tray) with its web server on. Open `http://localhost:8085/data.json`: if it loads, look for your CPU temperature `SensorId` and put it in `sensor_id` under `cpu_temp` in `%USERPROFILE%\.config\yasb\config.yaml`. If LibreHardwareMonitor asked about the PawnIO driver, install it and run the installer again.
</details>

<details>
<summary><b>The taskbar still looks like the normal Windows one</b></summary>

The Taskbar Styler mod isn't installed or is disabled. Open Windhawk, install *Windows 11 Taskbar Styler*, then run the installer again: it applies the dock style by itself.
</details>

<details>
<summary><b>The <kbd>Win</kbd> key opens the Start menu</b></summary>

The AutoHotkey script isn't running. Check for `win-launcher.lnk` in `shell:startup`, or run the installer again.
</details>

<details>
<summary><b><kbd>Alt</kbd> + <kbd>Space</kbd> opens something else</b></summary>

PowerToys Run uses the same shortcut. Let the installer remove PowerToys, or disable PowerToys Run in its settings.
</details>

<details>
<summary><b>I want the normal taskbar back right now</b></summary>

Run the uninstaller, or open Windhawk and disable the *Windows 11 Taskbar Styler* mod.
</details>

<details>
<summary><b>A script says it must run as administrator</b></summary>

Use `win11-catppuccin-tui.exe`, or open PowerShell with right click → **Run as administrator**.
</details>

## Credits

- Inspired by *Simple Windows 11 Catppuccin Mocha Rice* by u/strakerbit on r/desktops
- Color palette by [Catppuccin](https://catppuccin.com/)
- Built on [YASB](https://github.com/amnweb/yasb), [Flow Launcher](https://www.flowlauncher.com/), [AutoHotkey](https://www.autohotkey.com/), [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor), [cute-borders](https://github.com/keifufu/cute-borders), [Windhawk](https://windhawk.net/) and its [Windows 11 Taskbar Styler](https://windhawk.net/mods/windows-11-taskbar-styler) mod, [Fastfetch](https://github.com/fastfetch-cli/fastfetch), [Oh My Posh](https://ohmyposh.dev/) and [Nerd Fonts](https://www.nerdfonts.com/)

## Author

**Lucas Amorim (Kakaroto)**

<a href="https://github.com/lucaslima18"><img src="assets/badges/github.svg" alt="GitHub: lucaslima18" height="20"></a>
<a href="https://www.linkedin.com/in/lucas-amorim-b09691173/"><img src="assets/badges/linkedin.svg" alt="LinkedIn: Lucas Amorim" height="20"></a>
<a href="mailto:lucas.ala1999@gmail.com"><img src="assets/badges/email.svg" alt="Email: lucas.ala1999@gmail.com" height="20"></a>
