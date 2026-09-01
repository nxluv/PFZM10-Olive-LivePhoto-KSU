@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-PFZM10-Olive-KSU.ps1"
set "INSTALL_EXIT=%ERRORLEVEL%"
if not "%INSTALL_EXIT%"=="0" (
  echo.
  echo Installer stopped without rebooting the phone.
  pause
)
exit /b %INSTALL_EXIT%
