@echo off
setlocal EnableDelayedExpansion
title ESP32-S3 Display 5" (8048S050) Flasher
cd /d "%~dp0"

echo ===================================================
echo   Alhimik H2O-60 - ESP32-S3 Display 5" (8048S050)
echo ===================================================
echo.
echo IMPORTANT: Disconnect P1 UART cable from Arduino Mega
echo before flashing via USB-C!
echo.

if exist "%~dp0esp32s3_display_firmware.bin" goto flash_bin
if exist "%~dp0platformio_esp32s3_display\platformio.ini" goto flash_pio

echo [ERROR] Neither esp32s3_display_firmware.bin nor platformio.ini found!
pause
exit /b 1

:flash_bin
call :find_esptool
if errorlevel 1 exit /b 1
call :detect_port

echo Flashing ESP32-S3 Display (Bootloader + Partitions + Firmware + WebUI) on %PORT%...
"%ESPTOOL%" --chip esp32s3 --port %PORT% --baud 921600 write_flash --flash_mode qio --flash_freq 80m --flash_size 16MB -z ^
  0x0 "%~dp0esp32s3_display_bootloader.bin" ^
  0x8000 "%~dp0esp32s3_display_partitions.bin" ^
  0x10000 "%~dp0esp32s3_display_firmware.bin" ^
  0x610000 "%~dp0esp32s3_display_littlefs.bin"
if errorlevel 1 (
    echo.
    echo [ERROR] Flashing failed!
    echo Hold BOOT button, press RESET, release BOOT and try again.
    pause
    exit /b 1
)
goto done_ok

:flash_pio
cd /d "%~dp0platformio_esp32s3_display"
set "PIO=%USERPROFILE%\.platformio\penv\Scripts\pio.exe"
if not exist "%PIO%" set "PIO=pio"
echo [Step 1/2] Uploading ESP32-S3 Display Firmware and Partitions...
"%PIO%" run -t upload
if errorlevel 1 (
    echo [ERROR] Failed to upload firmware.
    pause
    exit /b 1
)
echo [Step 2/2] Uploading LittleFS Web Interface...
"%PIO%" run -t uploadfs
if errorlevel 1 (
    echo [ERROR] Failed to upload LittleFS.
    pause
    exit /b 1
)

:done_ok
echo.
echo ===================================================
echo [SUCCESS] ESP32-S3 Display Flashed Successfully!
echo AP: Alhimik_H2O-60_S3 (Pass: 12345678) IP: 192.168.4.1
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

:find_esptool
set "ESPTOOL="
if exist "%~dp0tools\esptool-win64\esptool.exe" set "ESPTOOL=%~dp0tools\esptool-win64\esptool.exe"
if not defined ESPTOOL if exist "%~dp0firmware_cache\esptool_pkg\esptool-win64\esptool.exe" set "ESPTOOL=%~dp0firmware_cache\esptool_pkg\esptool-win64\esptool.exe"
if not defined ESPTOOL if exist "%USERPROFILE%\.platformio\penv\Scripts\esptool.exe" set "ESPTOOL=%USERPROFILE%\.platformio\penv\Scripts\esptool.exe"
if not defined ESPTOOL (
    where esptool.exe >nul 2>nul
    if not errorlevel 1 set "ESPTOOL=esptool.exe"
)
if not defined ESPTOOL (
    echo [INFO] Downloading official esptool flasher...
    if not exist "%~dp0tools" mkdir "%~dp0tools"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; (New-Object System.Net.WebClient).DownloadFile('https://github.com/espressif/esptool/releases/download/v4.7.0/esptool-v4.7.0-win64.zip', '%~dp0tools\esptool.zip'); Expand-Archive -Path '%~dp0tools\esptool.zip' -DestinationPath '%~dp0tools' -Force; Remove-Item '%~dp0tools\esptool.zip' -Force"
    if exist "%~dp0tools\esptool-win64\esptool.exe" set "ESPTOOL=%~dp0tools\esptool-win64\esptool.exe"
)
if not defined ESPTOOL (
    echo [ERROR] Could not find or download esptool.exe!
    pause
    exit /b 1
)
exit /b 0
