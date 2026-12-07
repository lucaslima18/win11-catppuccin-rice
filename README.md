<div align="center">

<img src="assets/logo.svg" alt="Catppuccin Mocha Rice" width="100%">

<br>

**A one-click Catppuccin Mocha rice for Windows 11, and a one-click way back.**

[![Status](https://img.shields.io/badge/status-building%20in%20public-fab387?labelColor=1e1e2e)](#manual-steps)
[![Theme](https://img.shields.io/badge/theme-catppuccin%20mocha-cba6f7?labelColor=1e1e2e)](https://catppuccin.com/palette/)
[![Platform](https://img.shields.io/badge/platform-windows%2011-89b4fa?labelColor=1e1e2e)](#requirements)
[![Uninstall](https://img.shields.io/badge/uninstall-fully%20reversible-94e2d5?labelColor=1e1e2e)](#uninstall)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-a6e3a1?labelColor=1e1e2e)](https://github.com/lucaslima18/win11-catppuccin-rice/pulls)

![Windows 11](https://img.shields.io/badge/Windows%2011-0078D4?style=for-the-badge&logo=windows11&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE?style=for-the-badge&logo=powershell&logoColor=white)
![Chocolatey](https://img.shields.io/badge/Chocolatey-80B5E3?style=for-the-badge&logo=chocolatey&logoColor=white)
![YASB](https://img.shields.io/badge/YASB-status%20bar-313244?style=for-the-badge)
![Flow Launcher](https://img.shields.io/badge/Flow%20Launcher-launcher-1E1E2E?style=for-the-badge)
![Windhawk](https://img.shields.io/badge/Windhawk-mods-45475A?style=for-the-badge)
![Nerd Fonts](https://img.shields.io/badge/Nerd%20Fonts-JetBrainsMono-11111B?style=for-the-badge&logo=nerdfonts&logoColor=white)
![C](https://img.shields.io/badge/C-launcher-A8B9CC?style=for-the-badge&logo=c&logoColor=black)
![C#](https://img.shields.io/badge/C%23-launcher-512BD4?style=for-the-badge&logo=dotnet&logoColor=white)
![LLVM](https://img.shields.io/badge/LLVM-cross--compile-262D3A?style=for-the-badge&logo=llvm&logoColor=white)

</div>

---

## About

This project turns a stock Windows 11 desktop into a clean, minimal **[Catppuccin Mocha](https://catppuccin.com/palette/)** setup with a single command, and puts everything back the way it was with another.

It was inspired by the *Simple Windows 11 Catppuccin Mocha Rice* post by u/strakerbit on r/desktops. The original dotfiles are no longer online, so every config here was written from scratch.

Highlights:

- **One-click install** from `meu-rice.exe` or a single PowerShell command
- **Real uninstall**: every change is recorded in `state.json`, and the uninstaller undoes exactly that list
- **Multi-monitor aware**: a full bar on landscape screens, a compact one on portrait screens
- **Logs for every run**, with system-style timestamps
- **Never touches what you already had**: pre-installed programs are skipped, your config files are backed up

## What you get

| Piece | Tool | What it does |
|---|---|---|
| Top bar | [YASB](https://github.com/amnweb/yasb) | Virtual desktops, open apps, clock with calendar, weather, tray icons and volume |
| Taskbar | [Thide](https://github.com/amnweb/thide) | Hides the Windows taskbar for good (the YASB bar replaces it) |
| Launcher | [Flow Launcher](https://www.flowlauncher.com/) | Rofi-like app launcher on <kbd>Alt</kbd> + <kbd>Space</kbd>, with the [official Catppuccin theme](https://github.com/catppuccin/flow-launcher) |
| Window borders | [cute-borders](https://github.com/keifufu/cute-borders) | Colored borders around windows |
| Font | [JetBrainsMono Nerd Font](https://www.nerdfonts.com/) | Icons for the bar and the terminal |
| Terminal | PowerShell 7, [Oh My Posh](https://ohmyposh.dev/), [Fastfetch](https://github.com/fastfetch-cli/fastfetch) | Prompt and system info |
| Tweaks | [Windhawk](https://windhawk.net/) | Start menu and notification center styling (manual step, see below) |

Everything is themed with the Catppuccin Mocha palette:

| Base | Surface 0 | Text | Mauve | Lavender | Blue | Teal | Peach | Red |
|---|---|---|---|---|---|---|---|---|
| `#1e1e2e` | `#313244` | `#cdd6f4` | `#cba6f7` | `#b4befe` | `#89b4fa` | `#94e2d5` | `#fab387` | `#f38ba8` |

## Requirements

- Windows 11 (Windows 10 may work, but is not tested)
- An administrator account
- An internet connection
- Optional: a free [weatherapi.com](https://www.weatherapi.com/) key for the weather widget

[Chocolatey](https://chocolatey.org/) is installed automatically if it's missing.

## Quick start

### 1. Get the files

```powershell
git clone https://github.com/lucaslima18/win11-catppuccin-rice.git
cd win11-catppuccin-rice
```

Or download the ZIP from GitHub and extract it.

### 2. Set up the weather widget (optional)

```powershell
Copy-Item .\yasb\.env.example .\yasb\.env
notepad .\yasb\.env
```

Paste your weatherapi.com key and set your city:

```ini
YASB_WEATHER_API_KEY=your_api_key_here
YASB_WEATHER_LOCATION=Maceio, Alagoas, Brazil
```

`.env` is git-ignored, so your key never ends up on GitHub.

### 3. Run it

You can use the executable or the scripts. Both do exactly the same thing.

#### Option A: `meu-rice.exe` (recommended)

Double-click **`meu-rice.exe`**. Windows asks for administrator rights, then the menu opens:

```
    [1]  Install    apply the rice
    [2]  Uninstall  put Windows back the way it was before
    [0]  Exit
```

Press the number; there's no need to hit Enter.

> [!NOTE]
> The first time you open it, Windows SmartScreen may say *"Windows protected your PC"*, because the `.exe` is not digitally signed. Click **More info → Run anyway**. It only happens once.

> [!IMPORTANT]
> Keep `meu-rice.exe` inside the project folder. It only opens `menu.ps1`, so it needs the other files next to it.

#### Option B: PowerShell scripts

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

### 4. Finish up

Sign out or restart once, so the font loads everywhere.

## Using the desktop

| Shortcut | Action |
|---|---|
| <kbd>Alt</kbd> + <kbd>Space</kbd> | Flow Launcher (apps, files, web search, calculator) |
| <kbd>Win</kbd> | Start menu |
| <kbd>Win</kbd> + <kbd>Ctrl</kbd> + <kbd>←</kbd> / <kbd>→</kbd> | Switch virtual desktops |
| <kbd>Alt</kbd> + <kbd>Tab</kbd> | Switch windows |

On the bar:

- **Clock**: left click opens the calendar (with Brazilian holidays), right click shows the full date
- **Weather**: left click opens the forecast card, right click shows min / max
- **Volume**: left click opens the volume menu, right click mutes
- **Desktops**: click to switch, right click to rename or manage

## How it works

### Install

`install.ps1` runs these steps and logs each one:

1. Installs Chocolatey (if missing)
2. Checks for conflicts: PowerToys Run also uses <kbd>Alt</kbd> + <kbd>Space</kbd>, so it offers to remove it
3. Installs the Chocolatey packages, skipping the ones you already have
4. Downloads cute-borders and Thide from their GitHub releases
5. Copies the configs, backing up any file it replaces as `.bak`
6. Detects your monitors and assigns the bars
7. Applies the Catppuccin theme to Flow Launcher
8. Starts YASB and sets it to start with Windows

Every change is written to `state.json` as it happens, so even a run that stops halfway can be undone.

### Uninstall

`uninstall.ps1` reads `state.json` and undoes each change in reverse:

| The installer… | The uninstaller… |
|---|---|
| installed Chocolatey | removes it (only if nothing else depends on it) |
| installed packages | uninstalls those only; the ones you already had stay |
| removed PowerToys | reinstalls it |
| added Thide, cute-borders and the YASB autostart | removes them, and the taskbar comes back |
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

- **Full bar** (desktops, open apps, clock, weather, tray, volume) on landscape screens
- **Compact bar** (desktops and clock) on portrait screens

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

- **Windhawk**: open Windhawk and install the *Windows 11 Start Menu Styler* and *Windows 11 Notification Center Styler* mods
- **Windows Terminal**: apply the [Catppuccin Mocha theme](https://github.com/catppuccin/windows-terminal)

## Project structure

```
win11-catppuccin-rice/
├── meu-rice.exe          # double-click launcher (opens menu.ps1 as administrator)
├── menu.ps1              # interactive menu
├── install.ps1           # installer
├── uninstall.ps1         # uninstaller
├── build.ps1             # rebuilds meu-rice.exe on Windows (C# compiler that ships with Windows)
├── lib/
│   ├── banner.ps1        # logo, credits and color helpers
│   └── common.ps1        # logging, shared paths and state.json handling
├── yasb/
│   ├── config.yaml       # bars and widgets
│   ├── styles.css        # Catppuccin Mocha styles
│   └── .env.example      # weather key template
├── launcher/
│   ├── Launcher.cs       # launcher source (C#, used by build.ps1)
│   ├── app.manifest      # asks for administrator rights
│   ├── icon.ico          # app icon
│   └── native/           # launcher source (C), cross-compiled with LLVM
└── assets/
    └── logo.svg          # README logo
```

Created on your machine and git-ignored: `.env`, `state.json`, `logs/`.

## Building the launcher

`meu-rice.exe` is included, but you can rebuild it yourself.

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

Check that `yasb/.env` exists with a valid key, then run the installer again so it gets copied to `%USERPROFILE%\.config\yasb\.env`.
</details>

<details>
<summary><b><kbd>Alt</kbd> + <kbd>Space</kbd> opens something else</b></summary>

PowerToys Run uses the same shortcut. Let the installer remove PowerToys, or disable PowerToys Run in its settings.
</details>

<details>
<summary><b>I want my taskbar back right now</b></summary>

Run the uninstaller, or only bring the taskbar back with:

```powershell
& "$env:LOCALAPPDATA\thide\thide.exe" stop
```
</details>

<details>
<summary><b>A script says it must run as administrator</b></summary>

Use `meu-rice.exe`, or open PowerShell with right click → **Run as administrator**.
</details>

## Credits

- Inspired by *Simple Windows 11 Catppuccin Mocha Rice* by u/strakerbit on r/desktops
- Color palette by [Catppuccin](https://catppuccin.com/)
- Built on [YASB](https://github.com/amnweb/yasb), [Thide](https://github.com/amnweb/thide), [Flow Launcher](https://www.flowlauncher.com/), [cute-borders](https://github.com/keifufu/cute-borders), [Windhawk](https://windhawk.net/), [Fastfetch](https://github.com/fastfetch-cli/fastfetch), [Oh My Posh](https://ohmyposh.dev/) and [Nerd Fonts](https://www.nerdfonts.com/)

## Author

**Lucas Amorim (Kakaroto)**

[![GitHub](https://img.shields.io/badge/GitHub-lucaslima18-cba6f7?style=flat-square&logo=github&logoColor=1e1e2e)](https://github.com/lucaslima18)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Lucas%20Amorim-89b4fa?style=flat-square&logo=linkedin&logoColor=1e1e2e)](https://www.linkedin.com/in/lucas-amorim-b09691173/)
[![Email](https://img.shields.io/badge/Email-lucas.ala1999%40gmail.com-f5c2e7?style=flat-square&logo=gmail&logoColor=1e1e2e)](mailto:lucas.ala1999@gmail.com)
