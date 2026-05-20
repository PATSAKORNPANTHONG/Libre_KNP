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
    copy ".env.example" ".env" >nul
)

:: 2. Check for librechat.yaml
if not exist "librechat.yaml" (
    echo [INFO] librechat.yaml not found.
    echo [INFO] Copying template to librechat.yaml...
    copy "librechat.yaml.template" "librechat.yaml" >nul
)

:: 3. Check for docker-compose.override.yml
if not exist "docker-compose.override.yml" (
    echo [INFO] docker-compose.override.yml not found.
    echo [INFO] Copying template to docker-compose.override.yml...
    copy "docker-compose.override.yml.template" "docker-compose.override.yml" >nul
)

:: 4. First-Time Setup: KNP API Key
findstr /C:"KNP_API_KEY=your_knp_api_key_here" .env >nul
if %errorlevel% equ 0 (
    echo.
    echo ==========================================
    echo      First-Time Setup: KNP Lab AI
    echo ==========================================
    echo To use the custom AI models, you need a KNP API Key.
    echo.
    set /p knp_key="Please enter your KNP API Key (or press Enter to skip): "
    if not "%knp_key%"=="" (
        powershell -Command "(Get-Content .env) -replace 'KNP_API_KEY=your_knp_api_key_here', 'KNP_API_KEY=%knp_key%' | Set-Content .env"
        echo [SUCCESS] KNP API Key updated!
    ) else (
        echo [INFO] Skipping KNP API Key setup. You can add it later in .env.
    )
    
    :: Also generate a secure random CODEAPI_KEY if it's the default
    findstr /C:"CODEAPI_KEY=your_secure_codeapi_key" .env >nul
    if %errorlevel% equ 0 (
        echo [INFO] Generating secure CODEAPI_KEY...
        for /f "delims=" %%i in ('powershell -Command "[guid]::NewGuid().ToString().Replace('-', '')"') do set "gen_key=%%i"
        powershell -Command "(Get-Content .env) -replace 'CODEAPI_KEY=your_secure_codeapi_key', 'CODEAPI_KEY=%gen_key%' | Set-Content .env"
        powershell -Command "(Get-Content .env) -replace 'CODE_API_KEY=your_secure_codeapi_key', 'CODE_API_KEY=%gen_key%' | Set-Content .env"
    )
    echo.
    timeout /t 3
)

:: 5. Check if Docker is running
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
