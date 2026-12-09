@echo off
setlocal EnableExtensions
rem Renewable Energy AI launcher (Windows). Reads launcher.conf next to this file.
cd /d "%~dp0"
set "ROOT=%~dp0"
set "MODE=local"
set "CLOUD_URL="
set "OPEN_BROWSER=true"
if not exist "%ROOT%launcher.conf" goto :noconf
for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%ROOT%launcher.conf") do set "%%A=%%B"
if /i "%MODE%"=="cloud" goto :cloud
if /i not "%MODE%"=="local" goto :badmode

:local
set "PY="
if exist "%ROOT%.venv\Scripts\python.exe" set PY="%ROOT%.venv\Scripts\python.exe"
if not defined PY where py >nul 2>&1 && set PY=py -3
if not defined PY where python >nul 2>&1 && set PY=python
if not defined PY goto :nopy
%PY% "%ROOT%launcher\launch.py"
if errorlevel 1 goto :startfail
exit /b 0

:cloud
if "%CLOUD_URL%"=="" goto :nourl
echo %CLOUD_URL%| findstr /b /i "https://" >nul
if errorlevel 1 goto :badurl
echo %CLOUD_URL%| findstr /i "localhost 127.0.0.1" >nul
if not errorlevel 1 goto :localurl
where curl >nul 2>&1
if errorlevel 1 goto :openit
curl -fsS -m 15 -o nul "%CLOUD_URL%/api/health"
if errorlevel 1 goto :unreachable
:openit
echo Opening %CLOUD_URL%
if /i "%OPEN_BROWSER%"=="false" exit /b 0
start "" "%CLOUD_URL%"
exit /b 0

:noconf
echo ERROR: launcher.conf was not found next to this file.
goto :fail
:badmode
echo ERROR: Invalid MODE "%MODE%" in launcher.conf. Use cloud or local.
goto :fail
:nopy
echo ERROR: Python 3.10 or newer was not found. Install it from python.org (tick "Add python.exe to PATH"),
echo or use MODE=cloud in launcher.conf once the app is deployed.
goto :fail
:nourl
echo ERROR: CLOUD_URL is empty in launcher.conf. The HTTPS address must be set after the app is deployed.
echo No deployment URL has been configured yet.
goto :fail
:badurl
echo ERROR: CLOUD_URL must start with https:// 
goto :fail
:localurl
echo ERROR: CLOUD_URL points to this computer. Cloud mode needs the real deployed address.
goto :fail
:unreachable
echo ERROR: The website %CLOUD_URL% could not be reached or its health check failed.
echo Check your internet connection and CLOUD_URL.
goto :fail
:startfail
echo.
echo Startup failed. See the message above and logs\backend.log
:fail
echo.
pause
exit /b 1
