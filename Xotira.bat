@echo off
cd /d "%~dp0"
powershell -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Xotira.ps1"
if errorlevel 1 (
  echo.
  echo Xotira ishga tushmadi. Xato matni yuqorida va Xotira_xato.txt faylida.
  pause
)
