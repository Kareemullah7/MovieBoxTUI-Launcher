@echo off
chcp 65001 >nul
title MovieBox-TUI Launcher
powershell.exe -ExecutionPolicy Bypass -NoProfile -File "%~dp0MovieBoxTUI-Launcher.ps1"
