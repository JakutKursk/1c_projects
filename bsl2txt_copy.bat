@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

set "TARGET_DIR=%~1"
if "%TARGET_DIR%"=="" (
    set /p "TARGET_DIR=Введите путь к папке (Enter - текущая): "
)
if "%TARGET_DIR%"=="" set "TARGET_DIR=%~dp0"

if not exist "%TARGET_DIR%" (
    echo Папка не найдена: %TARGET_DIR%
    pause
    exit /b 1
)

echo Поиск .bsl файлов в: %TARGET_DIR%
set /a COUNT=0

for /r "%TARGET_DIR%" %%F in (*.bsl) do (
    copy /y "%%~fF" "%%~dpnF.txt" >nul
    if not errorlevel 1 (
        echo [OK] %%~fF  -^>  %%~dpnF.txt
        set /a COUNT+=1
    ) else (
        echo [ERR] Не удалось скопировать: %%~fF
    )
)

echo.
echo Скопировано файлов: !COUNT!
pause