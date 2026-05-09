@echo off
setlocal

REM --- Config: adjust these if your paths differ ---
set "ANDROID_HOME=C:\Users\arnol\AppData\Local\Android\Sdk"
set "ANDROID_SDK_ROOT=C:\Users\arnol\AppData\Local\Android\Sdk"
set "ANDROID_AVD_HOME=C:\Users\arnol\.android\avd"
set "AVD_NAME=Pixel_9"
REM --------------------------------------------------

set "EMULATOR=%ANDROID_HOME%\emulator\emulator.exe"

if not exist "%EMULATOR%" (
    echo [ERROR] emulator.exe not found at:
    echo   %EMULATOR%
    echo Check ANDROID_HOME in this script.
    pause
    exit /b 1
)

if not exist "%ANDROID_AVD_HOME%\%AVD_NAME%.avd" (
    echo [ERROR] AVD "%AVD_NAME%" not found at:
    echo   %ANDROID_AVD_HOME%\%AVD_NAME%.avd
    echo Available AVDs:
    "%EMULATOR%" -list-avds
    pause
    exit /b 1
)

echo Launching %AVD_NAME%...
echo Using emulator: %EMULATOR%
echo Using AVD home: %ANDROID_AVD_HOME%
echo.
"%EMULATOR%" -avd %AVD_NAME% -gpu host -verbose
echo.
echo Emulator exited with code %ERRORLEVEL%
pause

endlocal
