@echo off
setlocal

:: Force high-DPI scaling override to "Application" and launch the game full screen

set "APP=%~dp0game\lead_haul_2026.exe"
if not exist "%APP%" (
	echo File not found: %APP%
	pause
	exit /b 1
)

rem Write compatibility flag for the current user
reg add "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "%APP%" /d "~ HIGHDPIAWARE" /f >nul

cd game
start "" "%APP%"
