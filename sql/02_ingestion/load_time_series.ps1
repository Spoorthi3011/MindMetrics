$ErrorActionPreference = "Stop"

$projectRoot = (Resolve-Path "$PSScriptRoot\..\..").Path

$files = @(
    Get-ChildItem "$projectRoot\data\raw" -Recurse `
        -Filter "MHSDS Time_Series*.csv" |
    Sort-Object Name
)

if ($files.Count -ne 5) {
    throw "Expected 5 historical CSV files."
}

$sqlFile = Join-Path $projectRoot "sql\02_ingestion\load_time_series.sql"

$commands = @(
    '\set ON_ERROR_STOP on'
    'BEGIN;'
)

foreach ($file in $files) {

    $path = $file.FullName.Replace('\', '/').Replace("'", "''")
    $name = $file.Name.Replace("'", "''")

    $commands += @(
        "\echo Loading $name"

        "TRUNCATE TABLE staging.statistics_import;"

        "\copy staging.statistics_import FROM '$path' WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8')"

        "DELETE FROM bronze.time_series WHERE source_file = '$name';"

        "INSERT INTO bronze.time_series SELECT s.*, '$name', NOW() FROM staging.statistics_import s;"

        "SELECT '$name' AS source_file, COUNT(*) AS loaded_rows FROM bronze.time_series WHERE source_file = '$name';"
    )
}

$commands += 'COMMIT;'

$commands | Set-Content -Path $sqlFile -Encoding ASCII

psql -U postgres -d mindmetrics -v ON_ERROR_STOP=1 -f $sqlFile

if ($LASTEXITCODE -ne 0) {
    throw "Historical ingestion failed."
}

Write-Host "Historical ingestion completed successfully." -ForegroundColor Green