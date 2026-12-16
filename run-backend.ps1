$ErrorActionPreference = "Stop"

# Locate project root
$projectRoot = $PSScriptRoot
$envFile = Join-Path $projectRoot ".env"
$backendFolder = Join-Path $projectRoot "mtalk-desk-backend"

# Check required files
if (-not (Test-Path $envFile)) {
    throw ".env file not found in project root."
}

if (-not (Test-Path $backendFolder)) {
    throw "Backend folder not found."
}

# Load .env variables
Get-Content $envFile | ForEach-Object {
    $line = $_.Trim()

    if (-not $line -or $line.StartsWith("#")) {
        return
    }

    $separator = $line.IndexOf("=")

    if ($separator -lt 1) {
        throw "Invalid environment variable format."
    }

    $key = $line.Substring(0, $separator).Trim()
    $value = $line.Substring($separator + 1).Trim()

    [Environment]::SetEnvironmentVariable(
        $key,
        $value,
        "Process"
    )
}

# Validate required variables without displaying secrets
$requiredVariables = @(
    "DB_URL",
    "DB_USERNAME",
    "DB_PASSWORD"
)

foreach ($variable in $requiredVariables) {
    $value = [Environment]::GetEnvironmentVariable(
        $variable,
        "Process"
    )

    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "$variable is missing or empty in .env."
    }
}

Write-Host "MTALK Desk environment loaded." -ForegroundColor Green
Write-Host "Database URL: $env:DB_URL" -ForegroundColor Cyan
Write-Host "Database username: $env:DB_USERNAME" -ForegroundColor Cyan

# Start Spring Boot
Push-Location $backendFolder

try {
    Write-Host "Starting MTALK Desk backend..." -ForegroundColor Green
    & .\mvnw.cmd spring-boot:run
}
finally {
    Pop-Location
}
