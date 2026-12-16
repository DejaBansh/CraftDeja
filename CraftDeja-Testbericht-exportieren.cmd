@echo off
setlocal
if /i "%~1"=="--archive" (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\forever-ah-phase2\Export-TestReport.ps1" -Archive
) else if "%~1"=="" (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\forever-ah-phase2\Export-TestReport.ps1"
) else (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\forever-ah-phase2\Export-TestReport.ps1" -SavedVariables "%~f1"
)
set "rc=%errorlevel%"
if not defined CDJ_EXPORT_NOPAUSE pause
exit /b %rc%
