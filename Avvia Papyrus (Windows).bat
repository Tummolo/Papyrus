@echo off
rem Avvia Papyrus su Windows: doppio clic. Se serve scarica Godot 4.7 (una volta sola).
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0godot\tools\avvia_windows.ps1" %*
if errorlevel 1 pause
