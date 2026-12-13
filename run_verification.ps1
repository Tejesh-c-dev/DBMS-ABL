# Runs all Hotel Reservation System MySQL scripts in order and captures full output
# to mysql_verification_output.txt for inclusion in FINAL_DBMS_ABL_REPORT.md.

$ErrorActionPreference = "Stop"
$mysqlExe = "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe"
if (-not (Test-Path $mysqlExe)) {
    $mysqlExe = (Get-Command mysql -ErrorAction Stop).Source
}

$secPass = Read-Host "Enter MySQL root password" -AsSecureString
$bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secPass)
try {
    $env:MYSQL_PWD = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
} finally {
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
}

$outFile = Join-Path $PSScriptRoot "mysql_verification_output.txt"
"" | Set-Content -Path $outFile -Encoding UTF8

function Append-Section {
    param([string]$Title, [string]$Body)
    Add-Content -Path $outFile -Value ("`n" + ("=" * 80)) -Encoding UTF8
    Add-Content -Path $outFile -Value $Title -Encoding UTF8
    Add-Content -Path $outFile -Value ("=" * 80) -Encoding UTF8
    Add-Content -Path $outFile -Value $Body -Encoding UTF8
}

try {
    $scripts = @(
        "01_schema.sql",
        "02_logic.sql",
        "03_data.sql",
        "04_assignment_queries.sql",
        "05_reporting_queries.sql",
        "06_crud_procedures_triggers_demo.sql"
    )

    foreach ($s in $scripts) {
        Write-Host "Running $s..."
        $sql = Get-Content (Join-Path $PSScriptRoot $s) -Raw
        $res = ($sql | & $mysqlExe -u root --default-character-set=utf8mb4 --table 2>&1) -join "`n"
        if ($LASTEXITCODE -ne 0) {
            throw "Script $s failed with exit code $LASTEXITCODE`:`n$res"
        }
        Append-Section "SCRIPT: $s" $res
    }

    Write-Host "Capturing DDL & Routine/Trigger metadata..."
    $metaSql = @"
USE hotel_reservation_system;
SHOW TABLES;
DESCRIBE customers;
DESCRIBE room_types;
DESCRIBE rooms;
DESCRIBE bookings;
DESCRIBE booking_rooms;
SHOW PROCEDURE STATUS WHERE Db = 'hotel_reservation_system';
SHOW TRIGGERS FROM hotel_reservation_system;
"@
    $metaRes = ($metaSql | & $mysqlExe -u root --default-character-set=utf8mb4 --table 2>&1) -join "`n"
    Append-Section "DDL & METADATA VERIFICATION" $metaRes

    Write-Host "Running 07_trigger_validation_tests.sql (--force for expected SIGNAL rejections)..."
    $negSql = Get-Content (Join-Path $PSScriptRoot "07_trigger_validation_tests.sql") -Raw
    $negRes = ($negSql | & $mysqlExe -u root --default-character-set=utf8mb4 --table --force 2>&1) -join "`n"
    Append-Section "SCRIPT: 07_trigger_validation_tests.sql (Expected Rejection Tests)" $negRes

    Write-Host "Done! Output saved to $outFile"
}
finally {
    Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue
}
