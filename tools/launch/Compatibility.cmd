@echo off
cd /d "%~dp0"
start "" "%~dp0Saltwind.exe" --rendering-method gl_compatibility %*
