@echo off
cd /d "%~dp0"
start "" ".verify\Godot_v4.8-stable_win64.exe" --path . --windowed --resolution 1280x720 -- trial blind
