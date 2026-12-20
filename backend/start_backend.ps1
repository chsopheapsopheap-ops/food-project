# Starts the Khmer Eats backend: MySQL (XAMPP) + the PHP API.
# (KH) ចាប់ផ្តើម backend របស់ Khmer Eats៖ MySQL (XAMPP) និង PHP API។
#
# Usage / របៀបប្រើ:
#   powershell -ExecutionPolicy Bypass -File .\backend\start_backend.ps1
#
# Leave this window open while using the app.

$mysqlExe = 'C:\xampp\mysql\bin\mysqld.exe'
$mysqlCli = 'C:\xampp\mysql\bin\mysql.exe'
$myIni = 'C:\xampp\mysql\bin\my.ini'
$phpExe = 'C:\xampp\php\php.exe'
$backendDir = $PSScriptRoot
$apiPort = 8000

# Quiet "is something listening on this port?" check.
function Test-Port([int]$Port) {
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $client.Connect('127.0.0.1', $Port)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

foreach ($exe in @($mysqlExe, $mysqlCli, $phpExe)) {
    if (-not (Test-Path $exe)) {
        Write-Host "Missing $exe - is XAMPP installed at C:\xampp ?" -ForegroundColor Red
        exit 1
    }
}

# --- 1. MySQL ---------------------------------------------------------------
if (Test-Port 3306) {
    Write-Host 'MySQL is already running on port 3306.' -ForegroundColor Green
} else {
    Write-Host 'Starting MySQL...'
    Start-Process -FilePath $mysqlExe `
        -ArgumentList "--defaults-file=$myIni", '--standalone' `
        -WindowStyle Hidden

    $ready = $false
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 1
        if (Test-Port 3306) { $ready = $true; break }
    }
    if (-not $ready) {
        Write-Host 'MySQL did not start. Try the XAMPP Control Panel.' -ForegroundColor Red
        exit 1
    }
    Write-Host 'MySQL is up.' -ForegroundColor Green
}

# --- 2. Database schema -----------------------------------------------------
Write-Host 'Ensuring the khmer_eats database exists...'
Get-Content -Raw (Join-Path $backendDir 'schema.sql') | & $mysqlCli -u root
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Could not create the schema.' -ForegroundColor Red
    exit 1
}
Write-Host 'Database ready.' -ForegroundColor Green

# --- 3. PHP API -------------------------------------------------------------
if (Test-Port $apiPort) {
    Write-Host "Something is already using port $apiPort." -ForegroundColor Yellow
    exit 0
}

Write-Host ''
Write-Host "Khmer Eats API  ->  http://127.0.0.1:$apiPort/api" -ForegroundColor Cyan
Write-Host 'Press Ctrl+C to stop the API.' -ForegroundColor Cyan
Write-Host ''
& $phpExe -S "127.0.0.1:$apiPort" -t $backendDir
