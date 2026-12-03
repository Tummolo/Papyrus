@echo off
rem Crea sul Desktop uno zip con log e informazioni di sistema per segnalare un problema (vedi PLAYTEST.md).
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0godot\tools\diagnostica_windows.ps1"
pause
