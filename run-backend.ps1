
param(
    [ValidateSet("dev", "test")]
    [string]$Profile = "dev"
)

$ErrorActionPreference = "Stop"

# ==========================================
# 1. Locate Project Directories
# ==========================================

$projectRoot = $PSScriptRoot
$envFile = Join-Path $projectRoot ".env"
$backendFolder = Join-Path $projectRoot "mtalk-desk-backend"

if (-not (Test-Path $envFile)) {
    throw ".env file not found in project root."
}

if (-not (Test-Path $backendFolder)) {
    throw "Backend folder not found."
}

# ==========================================
# 2. Load .env Variables
# ==========================================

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

Write-Host "`nMTALK Desk environment loaded." -ForegroundColor Green

# ==========================================
# 3. Validate Profile Configuration
# ==========================================

if ($Profile -eq "dev") {

    $requiredVariables = @(
        "DB_URL",
        "DB_USERNAME",
        "DB_PASSWORD"
    )

    $databaseUrl = $env:DB_URL
}

elseif ($Profile -eq "test") {

    $requiredVariables = @(
        "TEST_DB_URL",
        "TEST_DB_USERNAME",
        "TEST_DB_PASSWORD"
    )

    $databaseUrl = $env:TEST_DB_URL

    if ($env:TEST_DB_URL -eq $env:DB_URL) {
        throw "Test database URL must be different from development database URL."
    }
}

foreach ($variable in $requiredVariables) {

    $value = [Environment]::GetEnvironmentVariable(
        $variable,
        "Process"
    )

    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "$variable is missing or empty in .env."
    }
}

# ==========================================
# 4. Display Selected Environment
# ==========================================

Write-Host "Selected profile: $Profile" -ForegroundColor Green
Write-Host "Database URL: $databaseUrl" -ForegroundColor Cyan

# Display username without displaying passwords
if ($Profile -eq "dev") {
    Write-Host "Database username: $env:DB_USERNAME" -ForegroundColor Cyan
}
else {
    Write-Host "Database username: $env:TEST_DB_USERNAME" -ForegroundColor Cyan
}

# ==========================================
# 5. Configure Java 25
# ==========================================

$javaHome = "C:\Program Files\Java\jdk-25"

if (-not (Test-Path "$javaHome\bin\java.exe")) {
    throw "Java 25 was not found at $javaHome"
}

$env:JAVA_HOME = $javaHome
$env:Path = "$javaHome\bin;$env:Path"

Write-Host "`nUsing Java 25:" -ForegroundColor Green
& "$javaHome\bin\java.exe" -version

# ==========================================
# 6. Activate Spring Boot Profile
# ==========================================

$env:SPRING_PROFILES_ACTIVE = $Profile

Write-Host "`nActive Spring Profile: $Profile" -ForegroundColor Green

# ==========================================
# 7. Start Spring Boot
# ==========================================

Push-Location $backendFolder

try {

    Write-Host "`nStarting MTALK Desk backend..." -ForegroundColor Green

    & .\mvnw.cmd spring-boot:run

}
finally {

    Pop-Location

}
