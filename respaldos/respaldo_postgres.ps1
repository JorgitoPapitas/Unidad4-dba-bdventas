$carpetaBackup = "$PSScriptRoot\backups"
if (!(Test-Path $carpetaBackup)) { New-Item -ItemType Directory -Path $carpetaBackup | Out-Null }

$fecha = Get-Date -Format "yyyyMMdd_HHmmss"
$archivo = "BDventas_$fecha.dump"
$rutaLocal = Join-Path $carpetaBackup $archivo
$logFile = Join-Path $carpetaBackup "historial_respaldos.log"

$inicio = Get-Date
docker exec pg_practica pg_dump -U postgres -Fc -d bdventas -f "/tmp/$archivo"
$exitCode = $LASTEXITCODE

if ($exitCode -eq 0) {
    docker cp "pg_practica:/tmp/$archivo" $rutaLocal
    docker exec pg_practica rm "/tmp/$archivo"
    $duracion = [math]::Round(((Get-Date) - $inicio).TotalSeconds, 2)
    $tamanoKB = [math]::Round((Get-Item $rutaLocal).Length / 1KB, 2)
    $mensaje = "[$fecha] EXITO | Duracion: ${duracion}s | ExitCode: $exitCode | Tamano: ${tamanoKB} KB | Archivo: $rutaLocal"
} else {
    $duracion = [math]::Round(((Get-Date) - $inicio).TotalSeconds, 2)
    $mensaje = "[$fecha] ERROR | Duracion: ${duracion}s | ExitCode: $exitCode | Fallo pg_dump"
}

Write-Host $mensaje
Add-Content -Path $logFile -Value $mensaje