@echo off
setlocal
cd /d "%~dp0"
set "GD=%USERPROFILE%\Desktop\Godot\Godot_v4.8-stable_win64_console.exe"
if not exist "%GD%" set "GD=%USERPROFILE%\Desktop\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%GD%" set "GD=godot.exe"
echo Preparando a ilha. Deixe a janela aberta e nao mova a camera.
"%GD%" --headless --path godot --import
if errorlevel 1 goto erro
"%GD%" --path godot --resolution 1280x720 --script res://desempenho.gd
if errorlevel 1 goto erro
exit /b 0
:erro
echo Nao foi possivel concluir. Confira o Godot 4.8 em Desktop\Godot ou no PATH.
pause
exit /b 1
