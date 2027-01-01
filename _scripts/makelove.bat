set NAME=lead_haul_2026
cd ..
makelove --config _scripts\makelove.toml win64
if errorlevel 1 (
    goto :build_failed
)

set "ARCHIVE=_makelove-build\win64\%NAME%-win64.zip"
set "BUILD_DIR=_makelove-build\win64\%NAME%"
7z x "%ARCHIVE%" "-o%BUILD_DIR%\game\" -y >nul
if errorlevel 1 goto :build_failed

del /Q "%ARCHIVE%"
if errorlevel 1 goto :build_failed

if not exist "misc\" (
    echo Required directory not found: misc
    goto :build_failed
)
xcopy "misc" "%BUILD_DIR%\game\misc\" /E /I /H /Y /Q >nul
if errorlevel 1 goto :build_failed

copy /Y "_scripts\%NAME%.bat" "%BUILD_DIR%\" >nul
if errorlevel 1 goto :build_failed

rem copy _scripts\%NAME%.bat _makelove-build\win64\%NAME%\

echo Build completed
exit /b 0

:build_failed
echo Build failed.
exit /b 1
