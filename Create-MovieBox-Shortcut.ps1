# ==============================================================================
# Create Desktop & Start Menu Shortcuts for MovieBox-TUI Launcher
# ==============================================================================

$scriptDir = $PSScriptRoot
if (-not $scriptDir) {
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
}

$targetBat = Join-Path -Path $scriptDir -ChildPath "moviebox.bat"

# Determine best icon
$iconPath = "$env:LOCALAPPDATA\Programs\MovieBox-Tui\bin\moviebox-tui.exe"
if (-not (Test-Path $iconPath)) {
    $iconPath = "$env:APPDATA\mpv\mpv.exe"
}
if (-not (Test-Path $iconPath)) {
    $iconPath = "$env:SystemRoot\System32\imageres.dll,189"
}

$wsh = New-Object -ComObject WScript.Shell

# 1. Desktop Shortcut
$desktopPath = [Environment]::GetFolderPath("Desktop")
$desktopLnk = Join-Path -Path $desktopPath -ChildPath "MovieBox-TUI.lnk"
$shortcut1 = $wsh.CreateShortcut($desktopLnk)
$shortcut1.TargetPath = $targetBat
$shortcut1.WorkingDirectory = $scriptDir
$shortcut1.Description = "MovieBox-TUI Launcher & Manager (Windows PowerShell)"
$shortcut1.IconLocation = $iconPath
$shortcut1.Save()
Write-Host "[OK] Desktop shortcut created: $desktopLnk" -ForegroundColor Green

# 2. Start Menu Programs Shortcut (Placed in Start Menu Programs folder for search & pinning)
$startMenuPrograms = [Environment]::GetFolderPath("Programs")
$startLnk = Join-Path -Path $startMenuPrograms -ChildPath "MovieBox-TUI.lnk"
$shortcut2 = $wsh.CreateShortcut($startLnk)
$shortcut2.TargetPath = $targetBat
$shortcut2.WorkingDirectory = $scriptDir
$shortcut2.Description = "MovieBox-TUI Launcher & Manager (Windows PowerShell)"
$shortcut2.IconLocation = $iconPath
$shortcut2.Save()
Write-Host "[OK] Start Menu shortcut created: $startLnk" -ForegroundColor Green

Write-Host ""
Write-Host "The shortcut is now available in your Start Menu and Desktop." -ForegroundColor Cyan
Write-Host "You can search 'MovieBox-TUI' in Start or right-click the shortcut in Start Menu to 'Pin to Start'." -ForegroundColor DarkCyan
