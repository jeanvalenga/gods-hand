@echo off
setlocal
cd /d "%~dp0"
set "GD=%USERPROFILE%\Desktop\Godot\Godot_v4.8-stable_win64_console.exe"
if not exist "%GD%" set "GD=%USERPROFILE%\Desktop\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%GD%" set "GD=godot.exe"
echo Mede o FPS da cidade cheia com a casa trocando pela versao simples em quatro distancias.
echo Leva uns 2 minutos. Deixe a janela aberta e nao mexa nela. No fim aparece uma tabela.
"%GD%" --headless --path godot --import
if errorlevel 1 goto erro
"%GD%" --path godot --script res://desempenho.gd -- --diagnostico --comparar-troca
if errorlevel 1 goto erro
exit /b 0
:erro
echo Nao foi possivel concluir. Confira o Godot 4.8 em Desktop\Godot ou no PATH.
pause
exit /b 1
