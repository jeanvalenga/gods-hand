@echo off
setlocal
cd /d "%~dp0"
set "GD=%USERPROFILE%\Desktop\Godot\Godot_v4.8-stable_win64_console.exe"
if not exist "%GD%" set "GD=%USERPROFILE%\Desktop\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%GD%" set "GD=godot.exe"
set "MODO="
choice /c 12 /m "1 Normal (opcoes do jogo) ou 2 Diagnostico (1280x720, sem VSync e sem limite de FPS)"
if errorlevel 3 goto erro
if errorlevel 2 set "MODO=--diagnostico"
echo Preparando a ilha. Deixe a janela aberta e nao mova a camera.
"%GD%" --headless --path godot --import
if errorlevel 1 goto erro
"%GD%" --path godot --script res://desempenho.gd -- %MODO%
if errorlevel 1 goto erro
exit /b 0
:erro
echo Nao foi possivel concluir. Confira o Godot 4.8 em Desktop\Godot ou no PATH.
pause
exit /b 1
