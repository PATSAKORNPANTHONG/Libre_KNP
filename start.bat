@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
cd /d "%SCRIPT_DIR%"

echo ==========================================
echo       LibreChat Docker Starter
echo ==========================================

:: 1. Check for .env file
if not exist ".env" (
    echo [INFO] .env file not found.
    echo [INFO] Copying .env.example to .env...
    copy ".env.example" ".env"
    echo [WARN] Created .env. Please open it and add your API keys!
    timeout /t 5
)

:: 2. Check if Docker is running
docker info >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Docker is not running or not in PATH.
    echo Please start Docker Desktop and try again.
    pause
    exit /b 1
)

echo.
echo [1] Start LibreChat (Normal)
echo [2] Update and Start (Pull latest images)
echo [3] Stop LibreChat
echo [4] View Logs
echo [5] Exit
echo.

set /p choice="Enter choice (1-5): "

if "%choice%"=="1" (
    echo [INFO] Starting containers...
    docker compose up -d
) else if "%choice%"=="2" (
    echo [INFO] Pulling latest images...
    docker compose pull
    echo [INFO] Starting containers...
    docker compose up -d
) else if "%choice%"=="3" (
    echo [INFO] Stopping containers...
    docker compose down
) else if "%choice%"=="4" (
    docker compose logs -f
) else if "%choice%"=="5" (
    exit /b 0
) else (
    echo [ERROR] Invalid choice.
    pause
    exit /b 1
)

if %errorlevel% equ 0 (
    if "%choice%"=="1" (
        echo.
        echo [SUCCESS] LibreChat is starting!
        echo [INFO] Access it at http://localhost:3080
    )
    if "%choice%"=="2" (
        echo.
        echo [SUCCESS] LibreChat is updated and starting!
        echo [INFO] Access it at http://localhost:3080
    )
)

echo.
pause
