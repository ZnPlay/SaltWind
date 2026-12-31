@echo off
cd /d "%~dp0"
start "" "%~dp0SaltWind.exe" --rendering-method gl_compatibility %*
