# MovieBox-TUI PowerShell Launcher & Manager

A lightweight, native Windows PowerShell management layer and interactive launcher for the **[MovieBox-TUI](https://github.com/mesamirh/MovieBox-Tui)** application.

This launcher acts as a Windows companion tool around MovieBox-TUI. It preserves the official MovieBox-TUI terminal user interface (TUI), native search, asynchronous range-based download engine, and media playback workflows without duplicating or replacing MovieBox-TUI's internal functionality.

---

## 🌟 Key Features

- **🚀 Direct Native Launching**: Runs `moviebox-tui.exe` in the attached terminal session with full keyboard, mouse, and Sixel/color support.
- **🔍 Auto-Detection**: Automatically detects existing installations of `moviebox-tui`, `mpv`, `ffmpeg`, `aria2c`, `yt-dlp`, `git`, and `scoop`.
- **🛡️ Safe Integration**: Never installs duplicate packages automatically and never modifies your existing `mpv.conf` or MPV player setup.
- **📁 Configuration Access**: Direct 1-click access to open `%APPDATA%\moviebox-tui` in Windows File Explorer (`config.json`, `addons_config.json`, `tv_config.json`).
- **📥 Downloads Access**: Direct 1-click access to open the active MovieBox download folder (`%USERPROFILE%\Downloads\MovieBox-TUI`), following official `Movies/` and `Series/` folder structures.
- **🎥 Player Health Check**: Probes MPV executable availability, versioning, and validates stream header injection and `moviebox_tracker.lua` state tracking.
- **🔄 Update Management**: Identifies your installation type (Official installer/standalone binary, Scoop, or Cargo) and offers guided updates with explicit confirmation.
- **🩺 9-Point Troubleshooting**: Built-in diagnostics suite for binaries, players, network/DNS connectivity, write permissions, PATH variables, and live application logs.

---

## 📋 Prerequisites & Ecosystem

The launcher connects your existing Windows utilities without installing extra duplicates or overriding custom player configurations:

| Tool | Purpose in System | Detection Methods |
| :--- | :--- | :--- |
| **MovieBox-TUI** | Primary TUI client for searching, streaming, downloading movies, TV shows, anime, & IPTV | `Get-Command moviebox-tui`, `%LOCALAPPDATA%\Programs\MovieBox-Tui\bin`, `%LOCALAPPDATA%\MovieBox-Tui`, Scoop shims, Cargo bin |
| **MPV** | Primary external video player for streaming and playback with position resume | `Get-Command mpv`, `%APPDATA%\mpv\mpv.com`, `%APPDATA%\mpv\mpv.exe`, `%LOCALAPPDATA%\Programs\mpv`, `C:\Program Files\mpv` |
| **FFmpeg** | Optional media transcoding and processing utility | `Get-Command ffmpeg`, `C:\ffmpeg\ffmpeg\bin\ffmpeg.exe` |
| **aria2c** | Optional multi-connection command-line downloader | `Get-Command aria2c`, `C:\aria2\aria2\aria2c.exe` |
| **yt-dlp** | Optional stream extractor and downloader | `Get-Command yt-dlp` |
| **Git** | Version control & update assistant | `Get-Command git`, `C:\Program Files\Git\cmd\git.exe` |

---

## 🚀 How to Run the Launcher

### Windows Terminal / PowerShell (Recommended)
Open PowerShell 5.1 or PowerShell 7+ in this folder:
```powershell
.\MovieBoxTUI-Launcher.ps1
```

If your system's script execution policy blocks scripts, launch with bypass:
```powershell
powershell.exe -ExecutionPolicy Bypass -File .\MovieBoxTUI-Launcher.ps1
```

### Double-Click Batch Launcher
Double-click `moviebox.bat` in File Explorer.

### Desktop & Start Menu Shortcuts
Run `Create-MovieBox-Shortcut.ps1` to place shortcuts on your **Desktop** and in your **Start Menu**:
```powershell
powershell.exe -ExecutionPolicy Bypass -File .\Create-MovieBox-Shortcut.ps1
```
Once created, **MovieBox-TUI** will immediately appear in your Windows Start search and can be pinned to Start.

---

## 🎮 Main Menu Overview

When launched, you are greeted with the interactive menu:

```
+--------------------------------------------+
|          MOVIEBOX-TUI MANAGER              |
+--------------------------------------------+
| 1. Launch MovieBox-TUI                     |
| 2. Check System / Dependencies             |
| 3. MovieBox-TUI Version                    |
| 4. MovieBox-TUI Help                       |
| 5. Open Configuration                      |
| 6. Open Downloads                          |
| 7. Check MPV                               |
| 8. Check FFmpeg / aria2 / yt-dlp           |
| 9. Update MovieBox-TUI                     |
| 10. Troubleshooting                        |
| 0. Exit                                    |
+--------------------------------------------+
```

### Option Details:

1. **Launch MovieBox-TUI (`Start-MovieBoxTui`)**:
   Starts the native `moviebox-tui.exe` binary. Keeps the terminal attached so keyboard shortcuts, mouse clicks, and terminal resize events work seamlessly.
2. **Check System / Dependencies (`Show-Dependencies`)**:
   Displays the status (`[OK]`, `[WARN]`, `[ERROR]`), exact filesystem path, and parsed version for MovieBox-TUI, MPV, FFmpeg, aria2c, and yt-dlp.
3. **MovieBox-TUI Version (`Show-MovieBoxVersion`)**:
   Executes `moviebox-tui --version` to query and verify the installed release version.
4. **MovieBox-TUI Help (`Show-MovieBoxHelp`)**:
   Displays the native command-line manual (`--help`), along with a quick-reference cheat-sheet for all global keyboard shortcuts, mouse controls, and in-app slash commands.
5. **Open Configuration (`Open-ConfigurationFolder`)**:
   Opens `%APPDATA%\moviebox-tui` in Windows File Explorer and lists all persisted config files (`config.json`, `addons_config.json`, `tv_config.json`).
6. **Open Downloads (`Open-DownloadsFolder`)**:
   Resolves the configured download directory (`config.json` or default `%USERPROFILE%\Downloads\MovieBox-TUI`) and opens it in File Explorer.
7. **Check MPV (`Check-Mpv`)**:
   Tests MPV executable invocation, displays version and placebo/ffmpeg libraries, and explains MovieBox-TUI's window-sizing and resume tracking.
8. **Check FFmpeg / aria2 / yt-dlp (`Check-ExtraTools`)**:
   Checks status for supplementary Windows media utilities in your environment.
9. **Update MovieBox-TUI (`Update-MovieBoxTui`)**:
   Queries GitHub API for the latest release tag (`mesamirh/MovieBox-Tui/releases/latest`), checks your installation method (Scoop, Cargo, or Standalone/Installer), and prompts for confirmation before upgrading.
10. **Troubleshooting (`Show-Troubleshooting`)**:
    Runs an automated 9-point diagnostic suite (binary presence, MPV execution test, network/DNS resolution, config & download write probes, log file inspection, and environment variables). Also includes quick utilities to view recent logs or copy paths to clipboard.

---

## ⚙️ Configuration Reference

MovieBox-TUI stores its settings under the user configuration directory:
- **Windows Config Directory**: `%APPDATA%\moviebox-tui` (`C:\Users\<User>\AppData\Roaming\moviebox-tui`)
- **Windows Data & Log Directory**: `%LOCALAPPDATA%\moviebox-tui` (`C:\Users\<User>\AppData\Local\moviebox-tui`)

### Persisted Files

| File | Location | Description |
| :--- | :--- | :--- |
| `config.json` | `%APPDATA%\moviebox-tui` | Main settings: `active_theme`, `default_player`, `download_dir`, `streaming_enabled`, `tv_enabled`, `addons_enabled`, `bdix_enabled` |
| `addons_config.json` | `%APPDATA%\moviebox-tui` | Installed community HTTP addon manifests (e.g. Cinemeta) |
| `tv_config.json` | `%APPDATA%\moviebox-tui` | Configured M3U playlists and Live TV channel sources |
| `history.json` | `%LOCALAPPDATA%\moviebox-tui` | Local watch history with timestamp resume positions |
| `logs/moviebox-tui_rCURRENT.log` | `%LOCALAPPDATA%\moviebox-tui\logs` | Active application log file (sanitized, max 5MB rotation) |

### Environment Variables

You can customize runtime behavior by setting environment variables in PowerShell or your Windows User Environment:

| Environment Variable | Allowed Values | Purpose |
| :--- | :--- | :--- |
| `MOVIEBOX_LOG` | `off`, `warn`, `info`, `debug`, `trace` | Controls logging level (default: `warn`). Set to `debug` for detailed troubleshooting |
| `MOVIEBOX_PLAYER` | `mpv`, `vlc`, `iina` | Forces preferred media player |
| `MOVIEBOX_MPV_PATH` | `C:\path\to\mpv.exe` | Explicit path to MPV binary |
| `MOVIEBOX_THEME` | `Mocha`, `Nord`, `Dracula`, `Gruvbox`, `RosePine`, etc. | Override interface theme |
| `MOVIEBOX_NO_IMAGE` | `1` or `true` | Disables image queries for pure-text terminals |

---

## 📥 Downloads Organization

MovieBox-TUI uses an internal asynchronous chunked download engine supporting resume (`.part` files and `.part.json` sidecars):

- **Default Root**: `%USERPROFILE%\Downloads\MovieBox-TUI`
- **Movies Directory**: `<base_dir>\Movies\<Title>\<Title>.<ext>`
- **Series Directory**: `<base_dir>\Series\<Title>\Season <N>\<Title> - S<N:02>E<E:02>.<ext>`
- **Subtitles**: Automatically downloaded alongside videos with ISO 639-1 language tags (e.g. `<Title>.en.srt`).

---

## ⌨️ In-App Keyboard & Slash Command Quick Reference

Inside MovieBox-TUI, you can navigate with both keyboard and mouse:

### Navigation & Mode Switching
- **`?`**: Mode-aware interactive help dialog
- **`Ctrl+S`**: Streaming Mode (MovieBox, 4KHDHub, BDIX)
- **`Ctrl+T`**: Live TV (IPTV) Mode
- **`Ctrl+A`**: Addon Mode (HTTP Addons)
- **`Ctrl+P`**: Cycle providers (`MovieBox` $\to$ `4KHDHub` $\to$ `BDIX`)
- **`Tab` / `Shift+Tab`**: Switch panes (Seasons $\leftrightarrow$ Episodes $\leftrightarrow$ Streams $\leftrightarrow$ Overview)
- **`d`**: Download current episode or full season batch
- **`o`**: Open player selection picker
- **`r`**: Refresh search results / stream list
- **`Ctrl+C` / `q`**: Quit MovieBox-TUI

### Search Bar Slash Commands
Type these directly into the search bar:
- `/browse`: Browse curated categories (Trending, Popular, Top Rated)
- `/history`: Open watch history with resume points
- `/config`: Manage IPTV playlists (TV Mode) or Addons (Addon Mode)
- `/theme`: Open interactive theme picker
- `/download-dir`: View, change, or reset the download directory
- `/clear-cache`: Clear temporary cached data
- `/update`: Check for updates on GitHub
- `/toggle-update`: Toggle startup update checks

---

## 🩺 Troubleshooting Guide

1. **"Player unavailable"**:
   - MovieBox-TUI cannot find `mpv.exe` on PATH or in standard folders.
   - Fix: Use Menu Option `7. Check MPV` to inspect MPV, or set `$env:MOVIEBOX_MPV_PATH = "C:\path\to\mpv.exe"`.
2. **"No playable mirrors" (4KHDHub)**:
   - 4KHDHub performs open-range probes on mirrors; rotating CDN links may occasionally be rate-limited or unavailable. Try another release or provider.
3. **"TV mode no channels"**:
   - Verify M3U playlist URLs via `/config` or inspect `%APPDATA%\moviebox-tui\tv_config.json`.
4. **Inspecting Diagnostic Logs**:
   - Choose Menu Option `10. Troubleshooting` $\to$ press `L` to view the last 25 lines of the active log file, or press `O` to open the log directory in File Explorer.
   - For full network traces, run `$env:MOVIEBOX_LOG = 'debug'` before launching.

---

## 📄 License & Credits

- **MovieBox-TUI**: Developed by [mesamirh](https://github.com/mesamirh/MovieBox-Tui) (Dual licensed under MIT / Apache-2.0).
- **Launcher**: Built as a native Windows PowerShell companion manager for MovieBox-TUI.
