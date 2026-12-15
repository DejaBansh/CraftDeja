@echo off
setlocal
set "outputDirectory=%~1"
if not defined outputDirectory set "outputDirectory=%~dp0..\..\reports\tests\forever-phase1-passiv"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Read-Phase1Report.ps1" -ReportVersion 1.0.0-offline.5 -OutputDirectory "%outputDirectory%"
set "readerExit=%errorlevel%"
if /i not "%~2"=="--no-pause" pause
exit /b %readerExit%
