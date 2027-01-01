@echo off
setlocal
cd /d "%~dp0"
set "GD=%USERPROFILE%\Desktop\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%GD%" set "GD=godot.exe"
start "" "%GD%" --path godot -- --arrastar-bem-e-mal
if errorlevel 1 pause
