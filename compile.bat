@echo off
rem Builds the mod jar into dist\. Double-click this file, or run from a terminal:
rem   compile.bat   /   compile.bat --here   /   compile.bat --mods "C:\path\to\instance\minecraft\mods"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\compile.ps1" %*
set CODE=%ERRORLEVEL%
pause
exit /b %CODE%
