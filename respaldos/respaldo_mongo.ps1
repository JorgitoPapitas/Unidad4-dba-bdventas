$carpetaBackup = "$PSScriptRoot\backups_mongo"
if (!(Test-Path $carpetaBackup)) { New-Item -ItemType Directory -Path $carpetaBackup | Out-Null }

$fecha = Get-Date -Format "yyyyMMdd_HHmmss"
$nombreCarpeta = "BDventas_$fecha"
$rutaLocal = Join-Path $carpetaBackup $nombreCarpeta
$logFile = Join-Path $carpetaBackup "historial_respaldos_mongo.log"

$inicio = Get-Date
$salidaDump = docker exec mongo_practica mongodump --db BDventas --out "/tmp/$nombreCarpeta" 2>&1
$exitCode = $LASTEXITCODE

if ($exitCode -eq 0) {
    docker cp "mongo_practica:/tmp/$nombreCarpeta" $rutaLocal
    docker exec mongo_practica rm -rf "/tmp/$nombreCarpeta"

    $textoDump = ($salidaDump | ForEach-Object { "$_" }) -join "`n"
    $totalDocs = 0
    foreach ($m in [regex]::Matches($textoDump, 'done dumping .+\((\d+) documents?\)')) {
        $totalDocs += [int]$m.Groups[1].Value
    }

    $duracion = [math]::Round(((Get-Date) - $inicio).TotalSeconds, 2)
    $mensaje = "[$fecha] EXITO | Duracion: ${duracion}s | ExitCode: $exitCode | Documentos: $totalDocs | Ruta: $rutaLocal"
} else {
    $duracion = [math]::Round(((Get-Date) - $inicio).TotalSeconds, 2)
    $mensaje = "[$fecha] ERROR | Duracion: ${duracion}s | ExitCode: $exitCode | Fallo mongodump"
}

Write-Host $mensaje
Add-Content -Path $logFile -Value $mensaje