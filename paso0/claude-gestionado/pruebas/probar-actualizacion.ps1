# Prueba, SIN administrador, la activacion y la restauracion de instalar.ps1 sobre instalaciones
# simuladas en %TEMP%. Usa las funciones REALES del instalador (Invoke-Activacion, Restore-Anterior,
# Test-Manifiesto, Get-Hashes, Test-MismosHashes, Remove-Temporales, [IO.File]::Replace con
# NullString) y solo sustituye Set-Seguro / Test-Protegido (necesitan administrador) por versiones vacias.
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\probar-actualizacion.ps1
$ErrorActionPreference = 'Stop'
$fuente = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\instalar.ps1') -Raw
$ini = $fuente.IndexOf('$SIN_RESPALDO = '); $fin = $fuente.IndexOf('$prep = $null; $respaldo')
Invoke-Expression $fuente.Substring($ini, $fin - $ini)
function Set-Seguro([string]$raiz) { }
function Test-Protegido([string]$raiz, [switch]$SoloEste) { }

$SID_PRUEBA = 'S-1-5-21-1-2-3-1001'
function New-Instalacion([string]$raiz, [string]$version) {
    New-Item -ItemType Directory -Path (Join-Path $raiz 'guardias') -Force | Out-Null
    "exe $version" | Set-Content (Join-Path $raiz 'guardias\modo.exe')
    $SID_PRUEBA | Set-Content (Join-Path $raiz 'guardias\exentos.txt')
    "{`"v`":`"$version`"}" | Set-Content (Join-Path $raiz 'managed-settings.json')
    [ordered]@{ kit = 'flujo-proyectos-kit'; commit = ('a' * 40); exento = $SID_PRUEBA
        sha256 = [ordered]@{ 'guardias\modo.exe' = Get-Hash (Join-Path $raiz 'guardias\modo.exe')
            'guardias\exentos.txt' = Get-Hash (Join-Path $raiz 'guardias\exentos.txt')
            'managed-settings.json' = Get-Hash (Join-Path $raiz 'managed-settings.json') } } |
        ConvertTo-Json | Set-Content (Join-Path $raiz 'guardias\instalacion.json') -Encoding ASCII
}
$fallos = 0
function Comprobar([string]$nombre, [bool]$ok) { if (-not $ok) { $script:fallos++ }; Write-Host ("{0}  {1}" -f $(if ($ok) { 'OK   ' } else { 'FALLO' }), $nombre) }
function Get-Temporales { @(Get-ChildItem $DESTINO -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*.nuevo' -or $_.Name -like '*.restaurar' }).Count }

# Escenario: $anterior = hay instalacion previa; $fallarEn = archivo (1..4) cuyo Replace falla
# (0 = ninguno); $persistente = el bloqueo sigue durante la restauracion; $falloVerif = falla la
# verificacion posterior (para la primera instalacion).
function Invoke-Escenario([string]$nombre, [bool]$anterior, [int]$fallarEn, [bool]$persistente, [bool]$falloVerif) {
    $base = Join-Path ([IO.Path]::GetTempPath()) ('flujo-act-' + [guid]::NewGuid().ToString('N'))
    $script:DESTINO = Join-Path $base 'ClaudeCode'; $script:MARCA = Join-Path $base 'marca'
    $prepE = Join-Path $base 'prep'
    New-Instalacion $prepE 'nueva'; $hashesNuevos = Get-Hashes $prepE
    $script:hayAnterior = $anterior; $script:respaldo = $null; $script:hashesAnteriores = $null
    if ($anterior) {
        New-Instalacion $DESTINO 'vieja'
        $script:hashesAnteriores = Get-Hashes $DESTINO
        $script:respaldo = Join-Path $base 'respaldo'
        Copy-Item -LiteralPath $DESTINO -Destination $respaldo -Recurse
    }
    'marca' | Set-Content $MARCA
    $bloqueo = $null; $resultado = $null
    try {
        try {
            if ($fallarEn -gt 0) { $bloqueo = [IO.File]::Open((Join-Path $DESTINO $ARCHIVOS[$fallarEn - 1]), 'Open', 'Read', 'None') }
            Invoke-Activacion $prepE $anterior
            if ($falloVerif) { throw 'fallo simulado de la verificacion' }
            Remove-Item -LiteralPath $MARCA -Force          # como el instalador tras verificar
            $resultado = 'activado'
        } catch {
            if ($bloqueo -and -not $persistente) { $bloqueo.Dispose(); $bloqueo = $null }
            try { Restore-Anterior; $resultado = 'restaurado' } catch { $resultado = 'restauracion-fallida' }
        }
    } finally { if ($bloqueo) { $bloqueo.Dispose() } }

    $marca = Test-Path $MARCA
    switch ($resultado) {
        'activado' {
            Comprobar "$($nombre): se activa" $true
            Comprobar "$($nombre): los 4 archivos son los nuevos" (Test-MismosHashes $DESTINO $hashesNuevos)
            Comprobar "$($nombre): el manifiesto nuevo coincide" (Test-Manifiesto $DESTINO)
            Comprobar "$($nombre): se retira la marca" (-not $marca)
        }
        'restaurado' {
            if ($anterior) {
                Comprobar "$($nombre): se restaura" $true
                Comprobar "$($nombre): los 4 archivos son exactamente los anteriores" (Test-MismosHashes $DESTINO $hashesAnteriores)
                Comprobar "$($nombre): el manifiesto anterior coincide" (Test-Manifiesto $DESTINO)
            } else {
                Comprobar "$($nombre): se retira la instalacion nueva (no habia nada)" (-not (Test-Path $DESTINO))
            }
            Comprobar "$($nombre): se retira la marca" (-not $marca)
        }
        'restauracion-fallida' {
            Comprobar "$($nombre): la restauracion falla y lo avisa" $persistente
            Comprobar "$($nombre): la marca QUEDA puesta para revisar a mano" $marca
        }
    }
    if (Test-Path $DESTINO) { Comprobar "$($nombre): no quedan temporales (.nuevo / .restaurar)" ((Get-Temporales) -eq 0 -or $resultado -eq 'restauracion-fallida') }
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}

Invoke-Escenario 'actualizacion sin fallo' $true 0 $false $false
foreach ($n in 1..4) { Invoke-Escenario "actualizacion, falla el archivo $n de 4" $true $n $false $false }
Invoke-Escenario 'actualizacion, bloqueo PERSISTENTE en el archivo 2' $true 2 $true $false
Invoke-Escenario 'primera instalacion sin fallo' $false 0 $false $false
Invoke-Escenario 'primera instalacion, falla la verificacion' $false 0 $false $true
Write-Host "$fallos fallos"
if ($fallos) { exit 1 }
