<#
.SYNOPSIS
    MovieBox-TUI Windows PowerShell Launcher and Manager
.DESCRIPTION
    A lightweight native Windows management layer and launcher for MovieBox-TUI.
    Provides dependency checking, MPV player verification, configuration and downloads
    access, diagnostics, updates, and troubleshooting.
.NOTES
    Compatible with Windows PowerShell 5.1 and PowerShell 7+
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    [Console]::InputEncoding  = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8
} catch {}

# ==============================================================================
# CONFIGURABLE PATH OVERRIDES
# If left empty (''), the script automatically detects the appropriate paths.
# ==============================================================================
$MovieBoxTuiPath   = ''
$DownloadDirectory = ''
$ConfigDirectory   = ''

# ==============================================================================
# UI HELPER FUNCTIONS
# ==============================================================================

function Write-Header {
    param([string]$Title = 'MOVIEBOX-TUI MANAGER')
    Clear-Host
    Write-Host '+------------------------------------------------------------------------------+' -ForegroundColor Cyan
    Write-Host '|                          MOVIEBOX-TUI MANAGER                                |' -ForegroundColor Cyan
    Write-Host '|           A Lightweight Windows Management Layer for MovieBox-TUI            |' -ForegroundColor DarkCyan
    Write-Host '+------------------------------------------------------------------------------+' -ForegroundColor Cyan
    if ($Title -and $Title -ne 'MOVIEBOX-TUI MANAGER') {
        Write-Host ''
        Write-Host "  :: $Title" -ForegroundColor Yellow
        Write-Host "  $('----------------------------------------')" -ForegroundColor DarkGray
    }
    Write-Host ''
}

function Write-StatusTag {
    param(
        [string]$Status,
        [string]$Message
    )
    switch ($Status) {
        'OK'    { Write-Host '  [OK]    ' -ForegroundColor Green -NoNewline }
        'WARN'  { Write-Host '  [WARN]  ' -ForegroundColor Yellow -NoNewline }
        'ERROR' { Write-Host '  [ERROR] ' -ForegroundColor Red -NoNewline }
        'INFO'  { Write-Host '  [INFO]  ' -ForegroundColor Cyan -NoNewline }
        default { Write-Host '  [ ]     ' -ForegroundColor Gray -NoNewline }
    }
    Write-Host $Message
}

function Pause-Console {
    param([string]$Prompt = 'Press Enter to return to menu...')
    Write-Host ''
    Write-Host "  $Prompt" -ForegroundColor DarkGray
    [void][System.Console]::ReadLine()
}

# ==============================================================================
# DETECTION & PATH RESOLUTION
# ==============================================================================

function Get-MovieBoxTuiExecutable {
    # 1. User manual override if valid
    if (-not [string]::IsNullOrEmpty($MovieBoxTuiPath)) {
        if (Test-Path -Path $MovieBoxTuiPath -PathType Leaf) {
            return (Resolve-Path -Path $MovieBoxTuiPath).Path
        }
    }

    # 2. Check PATH via Get-Command
    $cmd = Get-Command -Name 'moviebox-tui.exe', 'moviebox-tui' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd -and $cmd.Source -and (Test-Path -Path $cmd.Source -PathType Leaf)) {
        return $cmd.Source
    }

    # 3. Official standard Windows installation directories
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\MovieBox-Tui\bin\moviebox-tui.exe'),
        (Join-Path $env:LOCALAPPDATA 'MovieBox-Tui\moviebox-tui.exe'),
        (Join-Path $env:USERPROFILE 'scoop\shims\moviebox-tui.exe'),
        (Join-Path $env:USERPROFILE '.cargo\bin\moviebox-tui.exe'),
        'C:\Program Files\MovieBox-Tui\moviebox-tui.exe',
        'C:\Program Files (x86)\MovieBox-Tui\moviebox-tui.exe'
    )

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -Path $candidate -PathType Leaf)) {
            return (Resolve-Path -Path $candidate).Path
        }
    }

    return $null
}

function Get-MpvExecutable {
    # 1. Environment variable override
    if ($env:MOVIEBOX_MPV_PATH -and (Test-Path -Path $env:MOVIEBOX_MPV_PATH -PathType Leaf)) {
        return (Resolve-Path -Path $env:MOVIEBOX_MPV_PATH).Path
    }

    # 2. PATH resolution
    $cmd = Get-Command -Name 'mpv.exe', 'mpv.com', 'mpv' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd -and $cmd.Source -and (Test-Path -Path $cmd.Source -PathType Leaf)) {
        return $cmd.Source
    }

    # 3. Standard Windows MPV locations
    $candidates = @(
        (Join-Path $env:APPDATA 'mpv\mpv.com'),
        (Join-Path $env:APPDATA 'mpv\mpv.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\mpv\mpv.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\mpv\mpv.com'),
        'C:\Program Files\mpv\mpv.exe',
        'C:\Program Files (x86)\mpv\mpv.exe',
        (Join-Path $env:USERPROFILE 'scoop\shims\mpv.exe'),
        'C:\ProgramData\chocolatey\bin\mpv.exe'
    )

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -Path $candidate -PathType Leaf)) {
            return (Resolve-Path -Path $candidate).Path
        }
    }

    return $null
}

function Get-GenericToolInfo {
    param([string]$ToolName, [string[]]$CommandNames, [string[]]$Fallbacks)
    
    $resolvedPath = $null
    foreach ($cmdName in $CommandNames) {
        $found = Get-Command -Name $cmdName -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found -and $found.Source -and (Test-Path -Path $found.Source -PathType Leaf)) {
            $resolvedPath = $found.Source
            break
        }
    }

    if (-not $resolvedPath -and $Fallbacks) {
        foreach ($fb in $Fallbacks) {
            if ($fb -and (Test-Path -Path $fb -PathType Leaf)) {
                $resolvedPath = (Resolve-Path -Path $fb).Path
                break
            }
        }
    }

    $versionStr = 'Unknown'
    if ($resolvedPath) {
        try {
            switch -Wildcard ($ToolName) {
                'MPV' {
                    $out = & $resolvedPath --version 2>&1 | Out-String
                    if ($out -match 'mpv\s+([v\d\.\-\+a-zA-Z0-9]+)') {
                        $versionStr = $matches[1]
                    } else {
                        $versionStr = ($out -split '\r?\n')[0].Trim()
                    }
                }
                'FFmpeg' {
                    $out = & $resolvedPath -version 2>&1 | Out-String
                    if ($out -match 'ffmpeg\s+version\s+([^\s]+)') {
                        $versionStr = $matches[1]
                    } else {
                        $versionStr = ($out -split '\r?\n')[0].Trim()
                    }
                }
                'aria2c' {
                    $out = & $resolvedPath --version 2>&1 | Out-String
                    if ($out -match 'aria2\s+version\s+([^\s]+)') {
                        $versionStr = $matches[1]
                    } else {
                        $versionStr = ($out -split '\r?\n')[0].Trim()
                    }
                }
                'yt-dlp' {
                    $out = & $resolvedPath --version 2>&1 | Out-String
                    $versionStr = $out.Trim()
                }
                'Git' {
                    $out = & $resolvedPath --version 2>&1 | Out-String
                    if ($out -match 'git\s+version\s+([^\s]+)') {
                        $versionStr = $matches[1]
                    } else {
                        $versionStr = $out.Trim()
                    }
                }
                default {
                    $versionStr = 'Detected'
                }
            }
        } catch {
            $versionStr = 'Available (version query failed)'
        }
    }

    return [PSCustomObject]@{
        Name    = $ToolName
        Found   = ($resolvedPath -ne $null)
        Path    = $resolvedPath
        Version = $versionStr
    }
}

function Get-MovieBoxConfigDir {
    if (-not [string]::IsNullOrEmpty($ConfigDirectory)) {
        return $ConfigDirectory
    }
    return (Join-Path $env:APPDATA 'moviebox-tui')
}

function Get-MovieBoxDataDir {
    return (Join-Path $env:LOCALAPPDATA 'moviebox-tui')
}

function Get-MovieBoxLogFile {
    $dataDir = Get-MovieBoxDataDir
    $primaryLog = Join-Path $dataDir 'logs\moviebox-tui_rCURRENT.log'
    if (Test-Path -Path $primaryLog) {
        return $primaryLog
    }
    $roamingLog = Join-Path (Get-MovieBoxConfigDir) 'logs\moviebox-tui_rCURRENT.log'
    if (Test-Path -Path $roamingLog) {
        return $roamingLog
    }
    return $primaryLog
}

function Ensure-MovieBoxSubdir {
    param([string]$BasePath)
    if ([string]::IsNullOrEmpty($BasePath)) {
        return (Join-Path $env:USERPROFILE 'Downloads\MovieBox-TUI')
    }
    $leaf = Split-Path -Path $BasePath -Leaf
    if ($leaf -ieq 'MovieBox-TUI' -or $leaf -ieq 'MovieBox') {
        return $BasePath
    }
    return (Join-Path $BasePath 'MovieBox-TUI')
}

function Get-MovieBoxDownloadDir {
    if (-not [string]::IsNullOrEmpty($DownloadDirectory)) {
        return (Ensure-MovieBoxSubdir -BasePath $DownloadDirectory)
    }

    $cfgDir = Get-MovieBoxConfigDir
    $cfgFile = Join-Path $cfgDir 'config.json'
    if (Test-Path -Path $cfgFile) {
        try {
            $content = Get-Content -Path $cfgFile -Raw -ErrorAction Stop
            $json = ConvertFrom-Json -InputObject $content -ErrorAction Stop
            if ($json -and $json.PSObject.Properties['download_dir'] -and $json.download_dir) {
                $customPath = [string]$json.download_dir
                if ($customPath.Trim() -ne '') {
                    return (Ensure-MovieBoxSubdir -BasePath $customPath)
                }
            }
        } catch {}
    }

    $defaultWinDownload = Join-Path $env:USERPROFILE 'Downloads'
    return (Ensure-MovieBoxSubdir -BasePath $defaultWinDownload)
}

# ==============================================================================
# CORE FEATURES
# ==============================================================================

# 1. Launch MovieBox-TUI
function Start-MovieBoxTui {
    $exe = Get-MovieBoxTuiExecutable
    if (-not $exe) {
        Write-Header 'LAUNCH ERROR'
        Write-StatusTag 'ERROR' 'MovieBox-TUI executable (moviebox-tui.exe) could not be detected.'
        Write-Host ''
        Write-Host '  Expected locations:' -ForegroundColor DarkCyan
        Write-Host '   - %LOCALAPPDATA%\Programs\MovieBox-Tui\bin\moviebox-tui.exe' -ForegroundColor Gray
        Write-Host '   - %LOCALAPPDATA%\MovieBox-Tui\moviebox-tui.exe' -ForegroundColor Gray
        Write-Host '   - Anywhere on your Windows system PATH' -ForegroundColor Gray
        Write-Host ''
        Write-Host '  To configure a custom path, edit $MovieBoxTuiPath at the top of this script:' -ForegroundColor Yellow
        Write-Host '    $MovieBoxTuiPath = "C:\path\to\moviebox-tui.exe"' -ForegroundColor White
        Pause-Console
        return
    }

    Write-Host "  Launching MovieBox-TUI directly ($exe)..." -ForegroundColor Green
    Start-Sleep -Milliseconds 300

    try {
        & $exe
    } catch {
        Write-Host ''
        Write-StatusTag 'ERROR' "Failed to execute MovieBox-TUI: $_"
    }

    try { [Console]::ResetColor() } catch {}
    Write-Host ''
    Write-StatusTag 'INFO' 'MovieBox-TUI session ended.'
    Pause-Console
}

# 2. Check System / Dependencies
function Show-Dependencies {
    Write-Header 'SYSTEM AND DEPENDENCY STATUS'

    $mbExe = Get-MovieBoxTuiExecutable
    $mbVer = 'Unknown'
    if ($mbExe) {
        try {
            $verOut = & $mbExe --version 2>&1 | Out-String
            if ($verOut -match 'moviebox-tui\s+([^\s]+)') {
                $mbVer = $matches[1]
            } elseif ($verOut.Trim()) {
                $mbVer = $verOut.Trim()
            }
        } catch {
            $mbVer = 'Present (version query failed)'
        }
    }

    Write-Host '  PRIMARY APPLICATION:' -ForegroundColor Yellow
    if ($mbExe) {
        Write-StatusTag 'OK' 'MovieBox-TUI'
        Write-Host "         Path:    $mbExe" -ForegroundColor Gray
        Write-Host "         Version: $mbVer" -ForegroundColor White
    } else {
        Write-StatusTag 'ERROR' 'MovieBox-TUI (Not detected on PATH or standard install paths)'
        Write-Host '         Hint: Set $MovieBoxTuiPath in this script or install via official installer.' -ForegroundColor DarkGray
    }
    Write-Host ''

    Write-Host '  PRIMARY MEDIA PLAYER (Windows):' -ForegroundColor Yellow
    $mpv = Get-GenericToolInfo -ToolName 'MPV' -CommandNames @('mpv.exe', 'mpv.com', 'mpv') -Fallbacks @(
        (Join-Path $env:APPDATA 'mpv\mpv.com'),
        (Join-Path $env:APPDATA 'mpv\mpv.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\mpv\mpv.exe'),
        'C:\Program Files\mpv\mpv.exe'
    )
    if ($mpv.Found) {
        Write-StatusTag 'OK' 'MPV (Direct playback & moviebox_tracker.lua position resume)'
        Write-Host "         Path:    $($mpv.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($mpv.Version)" -ForegroundColor White
    } else {
        Write-StatusTag 'WARN' 'MPV (Not detected - required for video playback in MovieBox-TUI)'
        Write-Host '         Hint: Install MPV or place mpv.exe on PATH.' -ForegroundColor DarkGray
    }
    Write-Host ''

    Write-Host '  DETECTED MEDIA AND SYSTEM TOOLS:' -ForegroundColor Yellow

    $ffmpeg = Get-GenericToolInfo -ToolName 'FFmpeg' -CommandNames @('ffmpeg.exe', 'ffmpeg') -Fallbacks @('C:\ffmpeg\ffmpeg\bin\ffmpeg.exe')
    if ($ffmpeg.Found) {
        Write-StatusTag 'OK' 'FFmpeg'
        Write-Host "         Path:    $($ffmpeg.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($ffmpeg.Version)" -ForegroundColor White
    } else {
        Write-StatusTag 'INFO' 'FFmpeg (Optional media transcoding utility - not found)'
    }

    $aria2 = Get-GenericToolInfo -ToolName 'aria2c' -CommandNames @('aria2c.exe', 'aria2c') -Fallbacks @('C:\aria2\aria2\aria2c.exe')
    if ($aria2.Found) {
        Write-StatusTag 'OK' 'aria2c'
        Write-Host "         Path:    $($aria2.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($aria2.Version)" -ForegroundColor White
    } else {
        Write-StatusTag 'INFO' 'aria2c (Optional external downloader - not found)'
    }

    $ytdlp = Get-GenericToolInfo -ToolName 'yt-dlp' -CommandNames @('yt-dlp.exe', 'yt-dlp') -Fallbacks @()
    if ($ytdlp.Found) {
        Write-StatusTag 'OK' 'yt-dlp'
        Write-Host "         Path:    $($ytdlp.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($ytdlp.Version)" -ForegroundColor White
    } else {
        Write-StatusTag 'INFO' 'yt-dlp (Optional stream extractor - not found)'
    }

    $git = Get-GenericToolInfo -ToolName 'Git' -CommandNames @('git.exe', 'git') -Fallbacks @('C:\Program Files\Git\cmd\git.exe')
    if ($git.Found) {
        Write-StatusTag 'OK' 'Git'
        Write-Host "         Path:    $($git.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($git.Version)" -ForegroundColor White
    } else {
        Write-StatusTag 'INFO' 'Git (Version control helper - not found)'
    }

    Write-Host ''
    Write-Host '  Note: MovieBox-TUI uses its native built-in async download engine for media' -ForegroundColor DarkGray
    Write-Host '  and passes stream playback directly to MPV. No duplicate packages are installed.' -ForegroundColor DarkGray

    Pause-Console
}

# 3. MovieBox-TUI Version
function Show-MovieBoxVersion {
    Write-Header 'MOVIEBOX-TUI VERSION'

    $exe = Get-MovieBoxTuiExecutable
    if (-not $exe) {
        Write-StatusTag 'ERROR' 'MovieBox-TUI is not installed or not found on PATH.'
        Write-Host '  Version could not be detected automatically.' -ForegroundColor Red
        Pause-Console
        return
    }

    try {
        $rawVer = & $exe --version 2>&1 | Out-String
        $rawVer = $rawVer.Trim()

        Write-Host '  Binary Path: ' -ForegroundColor DarkGray -NoNewline
        Write-Host $exe -ForegroundColor White
        Write-Host ''

        if ($rawVer -match 'moviebox-tui\s+([^\s]+)') {
            Write-Host '  MovieBox-TUI version: ' -ForegroundColor Cyan -NoNewline
            Write-Host $matches[1] -ForegroundColor Green
        } elseif ($rawVer) {
            Write-Host '  MovieBox-TUI version: ' -ForegroundColor Cyan -NoNewline
            Write-Host $rawVer -ForegroundColor Green
        } else {
            Write-Host '  Version could not be detected automatically.' -ForegroundColor Yellow
        }
    } catch {
        Write-StatusTag 'ERROR' "Failed to query version: $_"
        Write-Host '  Version could not be detected automatically.' -ForegroundColor Yellow
    }

    Pause-Console
}

# 4. MovieBox-TUI Help
function Show-MovieBoxHelp {
    Write-Header 'MOVIEBOX-TUI MANUAL AND CONTROLS'

    $exe = Get-MovieBoxTuiExecutable
    if ($exe) {
        Write-Host '  [CLI HELP FROM NATIVE BINARY]' -ForegroundColor Yellow
        Write-Host '  --------------------------------------------------' -ForegroundColor DarkGray
        try {
            & $exe --help
        } catch {
            Write-Host "  Could not query binary help: $_" -ForegroundColor Red
        }
        Write-Host ''
    }

    Write-Host '  [OFFICIAL IN-APP SHORTCUTS AND CONTROLS]' -ForegroundColor Yellow
    Write-Host '  --------------------------------------------------' -ForegroundColor DarkGray
    Write-Host "  Press '?' anywhere inside MovieBox-TUI to open the mode-aware interactive help." -ForegroundColor Green
    Write-Host ''
    Write-Host '  GLOBAL SHORTCUTS:' -ForegroundColor Cyan
    Write-Host '    Arrow keys      : Navigate lists, tabs, and menus' -ForegroundColor White
    Write-Host '    Enter           : Open, play, or confirm selected item' -ForegroundColor White
    Write-Host '    Esc             : Go back, dismiss popup, or clear active search' -ForegroundColor White
    Write-Host '    Ctrl+S          : Switch to Streaming Mode' -ForegroundColor White
    Write-Host '    Ctrl+T          : Switch to Live TV (IPTV) Mode' -ForegroundColor White
    Write-Host '    Ctrl+A          : Switch to HTTP Addons Mode' -ForegroundColor White
    Write-Host '    Ctrl+P          : Cycle content providers (MovieBox -> 4KHDHub -> BDIX)' -ForegroundColor White
    Write-Host '    Tab / Shift+Tab : Switch details pane (Seasons, Episodes, Streams, Overview)' -ForegroundColor White
    Write-Host '    d               : Download episode / season batch' -ForegroundColor White
    Write-Host '    o               : Open player selection picker for stream' -ForegroundColor White
    Write-Host '    r               : Refresh search results / stream list' -ForegroundColor White
    Write-Host '    Ctrl+C / q      : Quit MovieBox-TUI and restore terminal' -ForegroundColor White
    Write-Host ''
    Write-Host '  IN-APP SLASH COMMANDS (Type into the search bar):' -ForegroundColor Cyan
    Write-Host '    /browse         : Browse curated categories (Trending, Popular, Top Rated)' -ForegroundColor White
    Write-Host '    /history        : View watch history with playback resume points' -ForegroundColor White
    Write-Host '    /config         : Manage IPTV playlists or Addons' -ForegroundColor White
    Write-Host '    /theme          : Open theme picker (Mocha, Nord, Dracula, Gruvbox, RosePine)' -ForegroundColor White
    Write-Host '    /download-dir   : View, change, or reset download directory' -ForegroundColor White
    Write-Host '    /clear-cache    : Clear temporary cache files' -ForegroundColor White
    Write-Host '    /update         : Check GitHub for new releases' -ForegroundColor White
    Write-Host '    /toggle-update  : Toggle automatic update checks on startup' -ForegroundColor White
    Write-Host '    /github         : Open project repository in default browser' -ForegroundColor White

    Pause-Console
}

# 5. Open Configuration
function Open-ConfigurationFolder {
    Write-Header 'MOVIEBOX-TUI CONFIGURATION'

    $configDir = Get-MovieBoxConfigDir
    Write-Host '  Configuration Directory (dirs::config_dir):' -ForegroundColor DarkGray
    Write-Host "  $configDir" -ForegroundColor White
    Write-Host ''

    if (-not (Test-Path -Path $configDir)) {
        try {
            New-Item -ItemType Directory -Path $configDir -Force | Out-Null
            Write-StatusTag 'INFO' 'Created configuration directory.'
        } catch {
            Write-StatusTag 'WARN' 'Configuration folder does not exist yet. It will be created on first run.'
        }
    }

    Write-Host '  Persisted Files in Config Directory:' -ForegroundColor Yellow
    $files = @(
        @{ Name = 'config.json'; Desc = 'Main settings (theme, default player, download dir, modes)' },
        @{ Name = 'addons_config.json'; Desc = 'Installed HTTP metadata and stream addons' },
        @{ Name = 'tv_config.json'; Desc = 'M3U playlist sources for Live TV mode' }
    )

    foreach ($f in $files) {
        $fullPath = Join-Path $configDir $f.Name
        if (Test-Path -Path $fullPath) {
            Write-StatusTag 'OK' "$($f.Name) (Present)"
        } else {
            Write-StatusTag 'INFO' "$($f.Name) (Not created yet - default used)"
        }
        Write-Host "         Purpose: $($f.Desc)" -ForegroundColor DarkGray
    }

    Write-Host ''
    Write-Host '  Opening configuration folder in Windows Explorer...' -ForegroundColor Green
    try {
        Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$configDir`""
    } catch {
        Write-StatusTag 'ERROR' "Could not launch Windows Explorer: $_"
    }

    Pause-Console
}

# 6. Open Downloads
function Open-DownloadsFolder {
    Write-Header 'MOVIEBOX-TUI DOWNLOADS'

    $downloadDir = Get-MovieBoxDownloadDir
    Write-Host '  Active Download Directory:' -ForegroundColor DarkGray
    Write-Host "  $downloadDir" -ForegroundColor White
    Write-Host ''

    if (-not (Test-Path -Path $downloadDir)) {
        try {
            New-Item -ItemType Directory -Path $downloadDir -Force | Out-Null
            Write-StatusTag 'INFO' 'Created download directory structure.'
        } catch {
            Write-StatusTag 'WARN' 'Download folder does not exist yet. It will be created when downloads start.'
        }
    }

    Write-Host '  Official Folder Organization:' -ForegroundColor Yellow
    Write-Host '    - Movies: <base_dir>\Movies\<Title>\<Title>.<ext>' -ForegroundColor Gray
    Write-Host '    - Series: <base_dir>\Series\<Title>\Season <N>\<Title> - S<N:02>E<E:02>.<ext>' -ForegroundColor Gray
    Write-Host '    - Resume: Partial downloads are saved as <dest>.part with .part.json sidecars.' -ForegroundColor Gray
    Write-Host ''

    Write-Host '  Opening downloads folder in Windows Explorer...' -ForegroundColor Green
    try {
        Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$downloadDir`""
    } catch {
        Write-StatusTag 'ERROR' "Could not launch Windows Explorer: $_"
    }

    Pause-Console
}

# 7. Check MPV
function Check-Mpv {
    Write-Header 'MPV MEDIA PLAYER DIAGNOSTICS'

    $mpvExe = Get-MpvExecutable
    if (-not $mpvExe) {
        Write-StatusTag 'ERROR' 'MPV executable was not found.'
        Write-Host ''
        Write-Host '  MovieBox-TUI requires an external media player on Windows (MPV is recommended).' -ForegroundColor Yellow
        Write-Host '  Place mpv.exe in %APPDATA%\mpv, %LOCALAPPDATA%\Programs\mpv, or on your system PATH.' -ForegroundColor Gray
        Write-Host '  Alternatively, set $env:MOVIEBOX_MPV_PATH to your custom mpv.exe.' -ForegroundColor Gray
        Pause-Console
        return
    }

    Write-StatusTag 'OK' 'MPV Executable Found'
    Write-Host "  Path: $mpvExe" -ForegroundColor White
    Write-Host ''

    Write-Host '  Querying MPV version and launch test...' -ForegroundColor Yellow
    try {
        $mpvOut = & $mpvExe --version 2>&1 | Out-String
        $lines = ($mpvOut -split '\r?\n') | Where-Object { $_.Trim() -ne '' }
        if ($lines.Count -gt 0) {
            Write-StatusTag 'OK' 'MPV launches successfully.'
            Write-Host ''
            Write-Host '  MPV Version Information:' -ForegroundColor Cyan
            foreach ($line in ($lines | Select-Object -First 5)) {
                Write-Host "    $line" -ForegroundColor Gray
            }
        } else {
            Write-StatusTag 'WARN' 'MPV executed but produced empty output.'
        }
    } catch {
        Write-StatusTag 'ERROR' "MPV test execution failed: $_"
    }

    Write-Host ''
    Write-Host '  MovieBox-TUI Playback Integration Details:' -ForegroundColor Yellow
    Write-Host '    - Window sizing: MovieBox-TUI sizes MPV to match your terminal window (--autofit=WxH).' -ForegroundColor DarkGray
    Write-Host "    - Position Resume: Injects 'moviebox_tracker.lua' into MPV to save resume timestamps every 5s." -ForegroundColor DarkGray
    Write-Host '    - Stream Headers: Passes Referer / User-Agent headers to MPV for protected CDNs.' -ForegroundColor DarkGray
    Write-Host '    - Existing MPV configuration (mpv.conf) is preserved untouched.' -ForegroundColor DarkGray

    Pause-Console
}

# 8. Check FFmpeg / aria2 / yt-dlp
function Check-ExtraTools {
    Write-Header 'EXTRA MEDIA UTILITIES STATUS'

    Write-Host '  Checking environment media utilities...' -ForegroundColor DarkGray
    Write-Host ''

    $ffmpeg = Get-GenericToolInfo -ToolName 'FFmpeg' -CommandNames @('ffmpeg.exe', 'ffmpeg') -Fallbacks @('C:\ffmpeg\ffmpeg\bin\ffmpeg.exe')
    if ($ffmpeg.Found) {
        Write-StatusTag 'OK' 'FFmpeg'
        Write-Host "         Path:    $($ffmpeg.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($ffmpeg.Version)" -ForegroundColor White
        Write-Host '         Status:  Available for media conversions and encoding.' -ForegroundColor DarkGray
    } else {
        Write-StatusTag 'INFO' 'FFmpeg not detected on PATH.'
    }
    Write-Host ''

    $aria2 = Get-GenericToolInfo -ToolName 'aria2c' -CommandNames @('aria2c.exe', 'aria2c') -Fallbacks @('C:\aria2\aria2\aria2c.exe')
    if ($aria2.Found) {
        Write-StatusTag 'OK' 'aria2c'
        Write-Host "         Path:    $($aria2.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($aria2.Version)" -ForegroundColor White
        Write-Host '         Status:  Available in system toolchain.' -ForegroundColor DarkGray
    } else {
        Write-StatusTag 'INFO' 'aria2c not detected on PATH.'
    }
    Write-Host ''

    $ytdlp = Get-GenericToolInfo -ToolName 'yt-dlp' -CommandNames @('yt-dlp.exe', 'yt-dlp') -Fallbacks @()
    if ($ytdlp.Found) {
        Write-StatusTag 'OK' 'yt-dlp'
        Write-Host "         Path:    $($ytdlp.Path)" -ForegroundColor Gray
        Write-Host "         Version: $($ytdlp.Version)" -ForegroundColor White
        Write-Host '         Status:  Available for web video extraction.' -ForegroundColor DarkGray
    } else {
        Write-StatusTag 'INFO' 'yt-dlp not detected on PATH.'
    }

    Write-Host ''
    Write-Host '  Note: MovieBox-TUI uses its own built-in asynchronous HTTP range-based download engine.' -ForegroundColor DarkGray
    Write-Host '  These tools are verified as part of your Windows multimedia toolkit.' -ForegroundColor DarkGray

    Pause-Console
}

# 9. Update MovieBox-TUI
function Update-MovieBoxTui {
    Write-Header 'UPDATE MOVIEBOX-TUI'

    $exe = Get-MovieBoxTuiExecutable
    $installType = 'Standalone'
    $currentVer = 'Unknown'

    if ($exe) {
        try {
            $verOut = & $exe --version 2>&1 | Out-String
            if ($verOut -match 'moviebox-tui\s+([^\s]+)') {
                $currentVer = $matches[1]
            }
        } catch {}

        if ($exe -like '*scoop*') {
            $installType = 'Scoop'
        } elseif ($exe -like '*\.cargo\bin\*') {
            $installType = 'Cargo'
        } elseif ($exe -like '*\Programs\MovieBox-Tui\*') {
            $installType = 'OfficialInstaller'
        }
    }

    Write-Host '  Current Installation Details:' -ForegroundColor Yellow
    Write-Host '    Executable: ' -ForegroundColor DarkGray -NoNewline
    Write-Host $(if ($exe) { $exe } else { 'Not installed / Not found' }) -ForegroundColor White
    Write-Host '    Version:    ' -ForegroundColor DarkGray -NoNewline
    Write-Host $currentVer -ForegroundColor White
    Write-Host '    Method:     ' -ForegroundColor DarkGray -NoNewline
    Write-Host $installType -ForegroundColor Cyan
    Write-Host ''

    Write-Host '  Checking latest release on GitHub (mesamirh/MovieBox-Tui)...' -ForegroundColor Yellow
    $latestTag = $null
    try {
        $release = Invoke-RestMethod -Uri 'https://api.github.com/repos/mesamirh/MovieBox-Tui/releases/latest' -Headers @{ 'User-Agent' = 'MovieBox-Launcher' } -UseBasicParsing -ErrorAction Stop
        if ($release -and $release.tag_name) {
            $latestTag = $release.tag_name.Trim()
        }
    } catch {
        Write-StatusTag 'WARN' "Could not connect to GitHub API to check latest version: $_"
    }

    if ($latestTag) {
        Write-Host '  Latest Version on GitHub: ' -ForegroundColor DarkGray -NoNewline
        Write-Host $latestTag -ForegroundColor Green
        Write-Host ''

        $cleanLatest = $latestTag.TrimStart('v')
        $cleanCurrent = $currentVer.TrimStart('v')

        if ($cleanCurrent -eq $cleanLatest) {
            Write-StatusTag 'OK' "You are running the latest version of MovieBox-TUI ($latestTag)."
        } else {
            Write-StatusTag 'INFO' "An update is available: $currentVer -> $latestTag"
        }
    }

    Write-Host ''
    Write-Host "  Update Options for Method '$installType':" -ForegroundColor Yellow

    if ($installType -eq 'Scoop') {
        Write-Host '  To update via Scoop:' -ForegroundColor Cyan
        Write-Host '    scoop update moviebox-tui' -ForegroundColor White
        Write-Host ''
        Write-Host "  Would you like to run 'scoop update moviebox-tui' now? (Y/N): " -ForegroundColor Yellow -NoNewline
        $ans = [System.Console]::ReadLine()
        if ($ans -and $ans.Trim().ToUpper() -eq 'Y') {
            try {
                scoop update moviebox-tui
            } catch {
                Write-StatusTag 'ERROR' "Scoop update failed: $_"
            }
        }
    } elseif ($installType -eq 'Cargo') {
        Write-Host '  To update via Cargo:' -ForegroundColor Cyan
        Write-Host '    cargo install --locked moviebox-tui' -ForegroundColor White
        Write-Host ''
        Write-Host '  Would you like to run Cargo update now? (Y/N): ' -ForegroundColor Yellow -NoNewline
        $ans = [System.Console]::ReadLine()
        if ($ans -and $ans.Trim().ToUpper() -eq 'Y') {
            try {
                cargo install --locked moviebox-tui
            } catch {
                Write-StatusTag 'ERROR' "Cargo update failed: $_"
            }
        }
    } else {
        Write-Host '  Official Windows Installer (mesamirh/MovieBox-Tui/install.ps1):' -ForegroundColor Cyan
        Write-Host '  Downloads official prebuilt x64/arm64 binary with SHA256 checksum verification.' -ForegroundColor Gray
        Write-Host ''
        Write-Host '  Would you like to run the official MovieBox-TUI updater script now? (Y/N): ' -ForegroundColor Yellow -NoNewline
        $ans = [System.Console]::ReadLine()
        if ($ans -and $ans.Trim().ToUpper() -eq 'Y') {
            try {
                Write-Host '  Fetching official installer...' -ForegroundColor Green
                $scriptContent = Invoke-RestMethod -Uri 'https://raw.githubusercontent.com/mesamirh/MovieBox-Tui/main/install.ps1' -UseBasicParsing
                $tempScript = Join-Path ([System.IO.Path]::GetTempPath()) 'moviebox_install.ps1'
                Set-Content -Path $tempScript -Value $scriptContent -Force
                & powershell.exe -ExecutionPolicy Bypass -File $tempScript -Force
                Remove-Item -Path $tempScript -Force -ErrorAction SilentlyContinue
                Write-StatusTag 'OK' 'Update process completed.'
            } catch {
                Write-StatusTag 'ERROR' "Official installer update failed: $_"
            }
        } else {
            Write-Host '  Update cancelled by user.' -ForegroundColor Gray
        }
    }

    Pause-Console
}

# 10. Troubleshooting
function Show-Troubleshooting {
    Write-Header 'SYSTEM TROUBLESHOOTING AND DIAGNOSTICS'

    $mbExe = Get-MovieBoxTuiExecutable
    if ($mbExe) {
        Write-StatusTag 'OK' "MovieBox-TUI binary found: $mbExe"
    } else {
        Write-StatusTag 'ERROR' 'MovieBox-TUI binary not found on system PATH or default directories.'
        Write-Host '         Fix: Run official installer or set $MovieBoxTuiPath in this script.' -ForegroundColor DarkGray
    }

    $mpvExe = Get-MpvExecutable
    if ($mpvExe) {
        Write-StatusTag 'OK' "MPV media player found: $mpvExe"
    } else {
        Write-StatusTag 'ERROR' 'MPV media player is missing.'
        Write-Host '         Fix: Install MPV or set $env:MOVIEBOX_MPV_PATH.' -ForegroundColor DarkGray
    }

    $ffmpeg = Get-GenericToolInfo -ToolName 'FFmpeg' -CommandNames @('ffmpeg.exe', 'ffmpeg') -Fallbacks @('C:\ffmpeg\ffmpeg\bin\ffmpeg.exe')
    if ($ffmpeg.Found) {
        Write-StatusTag 'OK' "FFmpeg found: $($ffmpeg.Path)"
    } else {
        Write-StatusTag 'INFO' 'FFmpeg not detected (optional).'
    }

    try {
        $dnsTest = [System.Net.Dns]::GetHostAddresses('api.github.com')
        if ($dnsTest -and $dnsTest.Count -gt 0) {
            Write-StatusTag 'OK' 'Network and DNS resolution active (api.github.com reachable).'
        } else {
            Write-StatusTag 'WARN' 'DNS resolution returned empty results for api.github.com.'
        }
    } catch {
        Write-StatusTag 'WARN' "Network connectivity check warning: $_"
    }

    $cfgDir = Get-MovieBoxConfigDir
    try {
        if (-not (Test-Path -Path $cfgDir)) {
            New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
        }
        $testFile = Join-Path $cfgDir ".probe_$([guid]::NewGuid().ToString('N'))"
        [System.IO.File]::WriteAllText($testFile, 'ok')
        if (Test-Path -Path $testFile) {
            Remove-Item -Path $testFile -Force
            Write-StatusTag 'OK' "Configuration directory writable: $cfgDir"
        }
    } catch {
        Write-StatusTag 'ERROR' "Configuration directory permission issue: $_"
    }

    $dlDir = Get-MovieBoxDownloadDir
    try {
        if (-not (Test-Path -Path $dlDir)) {
            New-Item -ItemType Directory -Path $dlDir -Force | Out-Null
        }
        $testFile = Join-Path $dlDir ".probe_$([guid]::NewGuid().ToString('N'))"
        [System.IO.File]::WriteAllText($testFile, 'ok')
        if (Test-Path -Path $testFile) {
            Remove-Item -Path $testFile -Force
            Write-StatusTag 'OK' "Download directory writable: $dlDir"
        }
    } catch {
        Write-StatusTag 'ERROR' "Download directory permission issue: $_"
    }

    $logFile = Get-MovieBoxLogFile
    if (Test-Path -Path $logFile) {
        $logInfo = Get-Item -Path $logFile
        Write-StatusTag 'OK' "Log file active: $logFile ($([math]::Round($logInfo.Length / 1KB, 1)) KB, modified $($logInfo.LastWriteTime))"
    } else {
        Write-StatusTag 'INFO' "Log file not created yet (will be generated at $logFile on run)."
    }

    Write-Host ''
    Write-Host '  ENVIRONMENT VARIABLES CHECK:' -ForegroundColor Yellow
    $envVars = @('MOVIEBOX_LOG', 'MOVIEBOX_PLAYER', 'MOVIEBOX_MPV_PATH', 'MOVIEBOX_THEME', 'MOVIEBOX_NO_IMAGE', 'MOVIEBOX_FOURKHDHUB_URL')
    $hasCustomEnv = $false
    foreach ($var in $envVars) {
        $val = [Environment]::GetEnvironmentVariable($var)
        if ($val) {
            Write-Host "    $var = $val" -ForegroundColor White
            $hasCustomEnv = $true
        }
    }
    if (-not $hasCustomEnv) {
        Write-Host '    No custom MOVIEBOX_* environment variables active (using default settings).' -ForegroundColor Gray
    }

    Write-Host ''
    Write-Host '  OFFICIAL TROUBLESHOOTING KNOWLEDGEBASE:' -ForegroundColor Yellow
    Write-Host '  1. Player unavailable:' -ForegroundColor Cyan
    Write-Host "     Ensure MPV is installed or set `$env:MOVIEBOX_MPV_PATH = 'C:\path\to\mpv.exe'." -ForegroundColor Gray
    Write-Host '  2. No playable mirrors (4KHDHub):' -ForegroundColor Cyan
    Write-Host '     Mirror links undergo open-range probe tests; rotating CDNs may be temporarily unavailable.' -ForegroundColor Gray
    Write-Host '  3. TV mode no channels:' -ForegroundColor Cyan
    Write-Host '     Open /config inside TV mode or check tv_config.json M3U playlist URLs.' -ForegroundColor Gray
    Write-Host '  4. Enable Detailed Debug Logs:' -ForegroundColor Cyan
    Write-Host "     Set `$env:MOVIEBOX_LOG = 'debug' before launching to capture full request traces." -ForegroundColor Gray

    Write-Host ''
    Write-Host '  TROUBLESHOOTING UTILITIES:' -ForegroundColor Yellow
    Write-Host '    [L] View last 25 lines of log file' -ForegroundColor White
    Write-Host '    [O] Open log directory in Windows Explorer' -ForegroundColor White
    Write-Host '    [C] Copy MovieBox-TUI executable path to clipboard' -ForegroundColor White
    Write-Host '    [P] Copy MPV executable path to clipboard' -ForegroundColor White
    Write-Host '    [Enter] Return to Main Menu' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  Select an option: ' -ForegroundColor Yellow -NoNewline

    $action = [System.Console]::ReadLine()
    if ($action) {
        switch ($action.Trim().ToUpper()) {
            'L' {
                if (Test-Path -Path $logFile) {
                    Write-Host ''
                    Write-Host "  --- LAST 25 LOG ENTRIES ($logFile) ---" -ForegroundColor Cyan
                    Get-Content -Path $logFile -Tail 25 | ForEach-Object {
                        if ($_ -match '\bERROR\b') {
                            Write-Host "  $_" -ForegroundColor Red
                        } elseif ($_ -match '\bWARN\b') {
                            Write-Host "  $_" -ForegroundColor Yellow
                        } else {
                            Write-Host "  $_" -ForegroundColor Gray
                        }
                    }
                    Pause-Console
                } else {
                    Write-Host '  Log file does not exist yet.' -ForegroundColor Yellow
                    Pause-Console
                }
            }
            'O' {
                $logDir = Split-Path -Path $logFile -Parent
                if (-not (Test-Path -Path $logDir)) {
                    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
                }
                Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$logDir`""
            }
            'C' {
                if ($mbExe) {
                    Set-Clipboard -Value $mbExe
                    Write-StatusTag 'OK' "Copied '$mbExe' to clipboard."
                    Pause-Console
                }
            }
            'P' {
                if ($mpvExe) {
                    Set-Clipboard -Value $mpvExe
                    Write-StatusTag 'OK' "Copied '$mpvExe' to clipboard."
                    Pause-Console
                }
            }
        }
    }
}

# ==============================================================================
# MAIN MENU LOOP
# ==============================================================================

function Show-MainMenu {
    while ($true) {
        Clear-Host
        Write-Host '+--------------------------------------------+' -ForegroundColor Cyan
        Write-Host '|          MOVIEBOX-TUI MANAGER              |' -ForegroundColor Cyan
        Write-Host '+--------------------------------------------+' -ForegroundColor Cyan
        Write-Host '| 1. Launch MovieBox-TUI                     |' -ForegroundColor White
        Write-Host '| 2. Check System / Dependencies             |' -ForegroundColor White
        Write-Host '| 3. MovieBox-TUI Version                    |' -ForegroundColor White
        Write-Host '| 4. MovieBox-TUI Help                       |' -ForegroundColor White
        Write-Host '| 5. Open Configuration                      |' -ForegroundColor White
        Write-Host '| 6. Open Downloads                          |' -ForegroundColor White
        Write-Host '| 7. Check MPV                               |' -ForegroundColor White
        Write-Host '| 8. Check FFmpeg / aria2 / yt-dlp           |' -ForegroundColor White
        Write-Host '| 9. Update MovieBox-TUI                     |' -ForegroundColor White
        Write-Host '| 10. Troubleshooting                        |' -ForegroundColor White
        Write-Host '| 0. Exit                                    |' -ForegroundColor White
        Write-Host '+--------------------------------------------+' -ForegroundColor Cyan
        Write-Host ''
        Write-Host '  Select an option [0-10]: ' -ForegroundColor Yellow -NoNewline

        $choice = [System.Console]::ReadLine()
        if ($null -eq $choice) { break }
        $choice = $choice.Trim()

        switch ($choice) {
            '1'  { Start-MovieBoxTui }
            '2'  { Show-Dependencies }
            '3'  { Show-MovieBoxVersion }
            '4'  { Show-MovieBoxHelp }
            '5'  { Open-ConfigurationFolder }
            '6'  { Open-DownloadsFolder }
            '7'  { Check-Mpv }
            '8'  { Check-ExtraTools }
            '9'  { Update-MovieBoxTui }
            '10' { Show-Troubleshooting }
            '0'  { 
                Write-Host "`n  Exiting MovieBox-TUI Manager. Goodbye!`n" -ForegroundColor Green
                return
            }
            default {
                Write-Host "`n  [!] Invalid selection. Please choose an option from 0 to 10." -ForegroundColor Red
                Start-Sleep -Milliseconds 800
            }
        }
    }
}

# Entry point
Show-MainMenu
