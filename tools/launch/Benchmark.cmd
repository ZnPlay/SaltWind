@echo off
setlocal
cd /d "%~dp0"
set "SW_MODE=tdm"
if /i "%~1"=="demolition" set "SW_MODE=demolition"
if /i not "%~1"=="" if /i not "%~1"=="tdm" if /i not "%~1"=="demolition" (
  echo Usage: Benchmark.cmd [tdm / demolition]
  exit /b 2
)
echo Mode: %SW_MODE%
echo Reports: "%APPDATA%\Godot\app_userdata\Saltwind\reports"
for /L %%I in (1,1,3) do (
  echo Run %%I/3 - keep the window focused. Esc cancels.
  start "" /wait "%~dp0Saltwind.exe" --disable-vsync --resolution 1280x720 -- --benchmark --mode=%SW_MODE% --seed=42001 --quality=low
  if errorlevel 1 goto failed
)
echo All three runs complete.
pause
exit /b 0
:failed
echo Benchmark stopped. Check the Saltwind logs.
pause
exit /b 1
