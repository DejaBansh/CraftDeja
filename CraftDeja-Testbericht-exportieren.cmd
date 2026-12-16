@echo off
setlocal
set "show="
if not defined CDJ_EXPORT_NOPAUSE if "%~1"=="" set "show=-Reveal"
if /i "%~1"=="--archive" (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\forever-ah-phase2\Export-TestReport.ps1" -Archive
) else if "%~1"=="" (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\forever-ah-phase2\Export-TestReport.ps1" %show%
) else (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\forever-ah-phase2\Export-TestReport.ps1" -SavedVariables "%~f1"
)
set "rc=%errorlevel%"
if not "%rc%"=="0" echo Berichtsexport fehlgeschlagen. Bitte SavedVariables und Dokumenteordner pruefen.
if not defined CDJ_EXPORT_NOPAUSE pause
exit /b %rc%
