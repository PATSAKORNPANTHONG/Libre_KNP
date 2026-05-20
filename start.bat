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

:: Use PowerShell to handle keys robustly (handles encoding and avoids empty keys)
powershell -NoProfile -Command ^
    "$env_file = '.env';" ^
    "$content = Get-Content $env_file -Raw;" ^
    "$updated = $false;" ^
    "function Sync-Key($key, $placeholder) {" ^
    "    if ($script:content -match [regex]::Escape($placeholder)) {" ^
    "        Write-Host \"`n==========================================\";" ^
    "        Write-Host \"      Setup: $key\";" ^
    "        Write-Host \"==========================================\";" ^
    "        $val = Read-Host \"Enter $key (or press Enter to skip)\";" ^
    "        if ($val) {" ^
    "            $script:content = $script:content -replace [regex]::Escape($placeholder), \"$key=$val\";" ^
    "            $script:updated = $true;" ^
    "        }" ^
    "    }" ^
    "};" ^
    "Sync-Key 'KNP_API_KEY' 'KNP_API_KEY=your_knp_api_key_here';" ^
    "Sync-Key 'OPENAI_API_KEY' 'OPENAI_API_KEY=user_provided';" ^
    "Sync-Key 'ANTHROPIC_API_KEY' 'ANTHROPIC_API_KEY=user_provided';" ^
    "if ($content -match 'CODEAPI_KEY=your_secure_codeapi_key') {" ^
    "    $gen = [guid]::NewGuid().ToString().Replace('-', '');" ^
    "    $content = $content -replace 'CODEAPI_KEY=your_secure_codeapi_key', \"CODEAPI_KEY=$gen\";" ^
    "    $content = $content -replace 'CODE_API_KEY=your_secure_codeapi_key', \"CODE_API_KEY=$gen\";" ^
    "    $updated = $true;" ^
    "    Write-Host '[INFO] Generated secure CODEAPI_KEY.';" ^
    "}" ^
    "if ($updated) {" ^
    "    [System.IO.File]::WriteAllText($env_file, $content, [System.Text.Encoding]::UTF8);" ^
    "}"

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
