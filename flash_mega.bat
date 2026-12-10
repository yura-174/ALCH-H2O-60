@echo off
setlocal EnableDelayedExpansion
title Arduino Mega 2560 Flasher
cd /d "%~dp0"

echo ===================================================
echo   Alhimik H2O-60 - Arduino Mega 2560 Flasher
echo ===================================================
echo.

if exist "%~dp0mega2560_firmware.hex" goto flash_hex
if exist "%~dp0platformio_mega2560\platformio.ini" goto flash_pio

echo [ERROR] Neither mega2560_firmware.hex nor platformio.ini found!
pause
exit /b 1

:flash_hex
call :find_avrdude
if errorlevel 1 exit /b 1
call :detect_port

echo Flashing Arduino Mega 2560 on %PORT%...
if defined AVRCONF (
    "%AVRDUDE%" -C "%AVRCONF%" -v -patmega2560 -cwiring -P%PORT% -b115200 -D -Uflash:w:"%~dp0mega2560_firmware.hex":i
) else (
    "%AVRDUDE%" -v -patmega2560 -cwiring -P%PORT% -b115200 -D -Uflash:w:"%~dp0mega2560_firmware.hex":i
)
if errorlevel 1 (
    echo.
    echo [ERROR] Flashing Arduino Mega 2560 failed!
    pause
    exit /b 1
)
goto done_ok

:flash_pio
cd /d "%~dp0platformio_mega2560"
set "PIO=%USERPROFILE%\.platformio\penv\Scripts\pio.exe"
if not exist "%PIO%" set "PIO=pio"
"%PIO%" run -t upload
if errorlevel 1 (pause & exit /b 1)

:done_ok
echo.
echo ===================================================
echo [SUCCESS] Arduino Mega 2560 Flashed Successfully!
echo ===================================================
pause
exit /b 0

:detect_port
set "DETECTED_PORT="
for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "$p = [System.IO.Ports.SerialPort]::GetPortNames() | Where-Object { $_ -ne 'COM1' } | Select-Object -First 1; if(-not $p){ $p = [System.IO.Ports.SerialPort]::GetPortNames() | Select-Object -First 1 }; $p"`) do set "DETECTED_PORT=%%P"
if defined DETECTED_PORT (set "DEFAULT_PORT=%DETECTED_PORT%") else (set "DEFAULT_PORT=COM3")
echo Detected COM port: %DEFAULT_PORT%
set "PORT="
set /p PORT="Enter COM port (press Enter for %DEFAULT_PORT%): "
if "%PORT%"=="" set "PORT=%DEFAULT_PORT%"
echo Using port: %PORT%
echo.
exit /b 0

:find_avrdude
set "AVRDUDE="
set "AVRCONF="
if exist "%~dp0tools\avrdude\avrdude.exe" (
    set "AVRDUDE=%~dp0tools\avrdude\avrdude.exe"
    if exist "%~dp0tools\avrdude\avrdude.conf" set "AVRCONF=%~dp0tools\avrdude\avrdude.conf"
)
if not defined AVRDUDE if exist "%USERPROFILE%\.platformio\packages\tool-avrdude\bin\avrdude.exe" (
    set "AVRDUDE=%USERPROFILE%\.platformio\packages\tool-avrdude\bin\avrdude.exe"
    set "AVRCONF=%USERPROFILE%\.platformio\packages\tool-avrdude\etc\avrdude.conf"
)
if not defined AVRDUDE (
    where avrdude >nul 2>nul
    if not errorlevel 1 set "AVRDUDE=avrdude"
)
if not defined AVRDUDE (
    echo [INFO] Downloading official avrdude for Arduino Mega 2560...
    if not exist "%~dp0tools\avrdude" mkdir "%~dp0tools\avrdude"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; (New-Object System.Net.WebClient).DownloadFile('https://github.com/avrdudes/avrdude/releases/download/v7.2/avrdude-v7.2-windows-x64.zip', '%~dp0tools\avrdude.zip'); Expand-Archive -Path '%~dp0tools\avrdude.zip' -DestinationPath '%~dp0tools\avrdude' -Force; Remove-Item '%~dp0tools\avrdude.zip' -Force"
    if exist "%~dp0tools\avrdude\avrdude.exe" (
        set "AVRDUDE=%~dp0tools\avrdude\avrdude.exe"
        if exist "%~dp0tools\avrdude\avrdude.conf" set "AVRCONF=%~dp0tools\avrdude\avrdude.conf"
    )
)
if not defined AVRDUDE (
    echo [ERROR] Could not find or download avrdude!
    pause
    exit /b 1
)
exit /b 0
