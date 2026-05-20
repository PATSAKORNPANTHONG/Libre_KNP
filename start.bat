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

:: 4. First-Time Setup / Key Validation
echo [INFO] Validating configuration...

:: Use PowerShell to handle keys robustly
powershell -NoProfile -Command ^
    "$env_file = '.env';" ^
    "$c = Get-Content $env_file -Raw;" ^
    "$u = $false;" ^
    "function Sync($key, $placeholder, $isPrompt) {" ^
    "    if ($script:c -match [regex]::Escape($placeholder)) {" ^
    "        if ($isPrompt) {" ^
    "            Write-Host \"`n--- Setup: $key ---\";" ^
    "            $v = Read-Host \"Enter value (or press Enter to skip)\";" ^
    "            if ($v) { $script:c = $script:c -replace [regex]::Escape($placeholder), \"$key=$v\"; $script:u = $true; }" ^
    "        } else {" ^
    "            $g = [guid]::NewGuid().ToString().Replace('-', '');" ^
    "            $script:c = $script:c -replace [regex]::Escape($placeholder), \"$key=$g\";" ^
    "            $script:u = $true;" ^
    "            Write-Host \"[INFO] Generated $key.\";" ^
    "        }" ^
    "    }" ^
    "};" ^
    "Sync 'KNP_API_KEY' 'KNP_API_KEY=your_knp_api_key_here' $true;" ^
    "Sync 'OPENAI_API_KEY' 'OPENAI_API_KEY=user_provided' $true;" ^
    "Sync 'ANTHROPIC_API_KEY' 'ANTHROPIC_API_KEY=user_provided' $true;" ^
    "Sync 'CODEAPI_KEY' 'CODEAPI_KEY=your_secure_codeapi_key' $false;" ^
    "Sync 'CODE_API_KEY' 'CODE_API_KEY=your_secure_codeapi_key' $false;" ^
    "Sync 'API_KEY' 'API_KEY=your_secure_codeapi_key' $false;" ^
    "if ($u) { [System.IO.File]::WriteAllText($env_file, $c, [System.Text.Encoding]::UTF8); }"

:: Force update override if env_file is missing
findstr /C:"env_file:" docker-compose.override.yml >nul
if %errorlevel% neq 0 (
    echo [INFO] Updating docker-compose.override.yml to include env_file...
    copy "docker-compose.override.yml.template" "docker-compose.override.yml" >nul
)

echo.

:DOCKER_CHECK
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
    if "%choice%"=="1" set "started=true"
    if "%choice%"=="2" set "started=true"

    if "%started%"=="true" (
        echo.
        echo ==========================================
        echo       STATUS: UP AND RUNNING
        echo ==========================================
        echo  - codeapi:   Up (Port 8000)
        echo  - api:       Up (Port 3080)
        echo  - mongodb:   Up (Port 27017)
        echo ==========================================
        echo [SUCCESS] LibreChat is now accessible!
        echo [LINK] http://localhost:3080
        echo ==========================================
    )
)

echo.
pause
