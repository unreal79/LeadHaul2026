@echo off
setlocal

cd /d "%~dp0"

for %%f in (*.wav) do (
    echo Converting: %%~nxf
    ffmpeg -n -i "%%f" -vn -c:a libmp3lame -b:a 128k "%%~nf.mp3"
)

echo Done.
pause
