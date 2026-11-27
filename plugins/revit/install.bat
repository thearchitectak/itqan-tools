@echo off
setlocal
set "DEST=%APPDATA%\pyRevit\Extensions"
if not exist "%DEST%" mkdir "%DEST%"
if exist "%DEST%\ITQAN.extension" rmdir /S /Q "%DEST%\ITQAN.extension"
xcopy /E /I /Y /Q "%~dp0ITQAN.extension" "%DEST%\ITQAN.extension" >nul
if errorlevel 1 (
  echo Could not copy the files. Extract the ZIP first, then run install.bat again.
  pause
  exit /b 1
)
echo.
echo ITQAN Tools for Revit were installed to:
echo   %DEST%\ITQAN.extension
echo.
echo pyRevit must be installed (free): https://github.com/pyrevitlabs/pyRevit/releases
echo Open Revit, then pyRevit tab ^> Reload (or restart Revit). The ITQAN tab appears on the ribbon.
echo.
pause
