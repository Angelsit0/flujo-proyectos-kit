# Prueba, SIN administrador, la logica de actualizacion y restauracion de instalar.ps1 sobre una
# instalacion simulada en %TEMP%. Usa las funciones reales del instalador (Test-Manifiesto,
# Get-Hashes, Test-MismosHashes, Remove-Temporales y el reemplazo con [IO.File]::Replace) y
# solo sustituye Set-Seguro / Test-Protegido (que necesitan administrador) por versiones vacias.
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\probar-actualizacion.ps1
$ErrorActionPreference = 'Stop'
$fuente = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\instalar.ps1') -Raw
$ini = $fuente.IndexOf('$SIN_RESPALDO = '); $fin = $fuente.IndexOf('$prep = $null; $respaldo')
Invoke-Expression $fuente.Substring($ini, $fin - $ini)
$i = $fuente.IndexOf('function Restore-Anterior'); $j = $fuente.IndexOf("`ntry {", $i)
$defRestore = $fuente.Substring($i, $j - $i)
function Set-Seguro([string]$raiz) { }
function Test-Protegido([string]$raiz, [switch]$SoloEste) { }

function New-Instalacion([string]$raiz, [string]$version) {
    New-Item -ItemType Directory -Path (Join-Path $raiz 'guardias') -Force | Out-Null
    "exe $version" | Set-Content (Join-Path $raiz 'guardias\modo.exe')
    'S-1-5-21-1-2-3-1001' | Set-Content (Join-Path $raiz 'guardias\exentos.txt')
    "{`"v`":`"$version`"}" | Set-Content (Join-Path $raiz 'managed-settings.json')
    [ordered]@{ kit = 'flujo-proyectos-kit'; commit = ('a' * 40); exento = 'S-1-5-21-1-2-3-1001'
        sha256 = [ordered]@{ 'guardias\modo.exe' = Get-Hash (Join-Path $raiz 'guardias\modo.exe')
            'guardias\exentos.txt' = Get-Hash (Join-Path $raiz 'guardias\exentos.txt')
            'managed-settings.json' = Get-Hash (Join-Path $raiz 'managed-settings.json') } } |
        ConvertTo-Json | Set-Content (Join-Path $raiz 'guardias\instalacion.json') -Encoding ASCII
}
function Invoke-Actualizacion([int]$fallarEn) {
    # Copia de la secuencia de actualizacion del paso 8 de instalar.ps1; $fallarEn bloquea el
    # archivo numero N (1..4) para que su Replace falle a mitad.
    $bloqueo = $null
    try {
        $n = 0
        foreach ($rel in $ARCHIVOS) {
            $n++
            if ($n -eq $fallarEn) { $bloqueo = [IO.File]::Open((Join-Path $DESTINO $rel), 'Open', 'Read', 'None') }
            $tmp = Join-Path $DESTINO ($rel + '.nuevo')
            Copy-Item -LiteralPath (Join-Path $prep $rel) -Destination $tmp -Force
            [IO.File]::Replace($tmp, (Join-Path $DESTINO $rel), $SIN_RESPALDO)
        }
        return 'actualizado'
    } catch {
        if ($bloqueo) { $bloqueo.Dispose(); $bloqueo = $null }
        Invoke-Expression $defRestore
        Restore-Anterior
        return 'restaurado'
    } finally { if ($bloqueo) { $bloqueo.Dispose() } }
}

$fallos = 0
function Comprobar([string]$nombre, [bool]$ok) { if (-not $ok) { $script:fallos++ }; Write-Host ("{0}  {1}" -f $(if ($ok) { 'OK   ' } else { 'FALLO' }), $nombre) }

foreach ($caso in 0, 1, 2, 3, 4) {
    $base = Join-Path ([IO.Path]::GetTempPath()) ('flujo-act-' + [guid]::NewGuid().ToString('N'))
    $DESTINO = Join-Path $base 'ClaudeCode'; $prep = Join-Path $base 'prep'; $MARCA = Join-Path $base 'marca'
    New-Instalacion $DESTINO 'vieja'; New-Instalacion $prep 'nueva'
    'x' | Set-Content $MARCA
    $hayAnterior = $true; $respaldo = Join-Path $base 'respaldo'
    Copy-Item -LiteralPath $DESTINO -Destination $respaldo -Recurse
    $hashesAnteriores = Get-Hashes $DESTINO
    $hashesNuevos = Get-Hashes $prep
    $r = Invoke-Actualizacion $caso
    $temporales = @(Get-ChildItem $DESTINO -Recurse -File | Where-Object { $_.Name -like '*.nuevo' -or $_.Name -like '*.restaurar' }).Count
    if ($caso -eq 0) {
        Comprobar 'sin fallo: se actualiza' ($r -eq 'actualizado')
        Comprobar 'sin fallo: los 4 archivos son los nuevos' (Test-MismosHashes $DESTINO $hashesNuevos)
        Comprobar 'sin fallo: el manifiesto nuevo coincide' (Test-Manifiesto $DESTINO)
    } else {
        Comprobar "fallo en el archivo $caso de 4: se restaura" ($r -eq 'restaurado')
        Comprobar "fallo en el archivo $($caso): los 4 archivos son exactamente los anteriores" (Test-MismosHashes $DESTINO $hashesAnteriores)
        Comprobar "fallo en el archivo $($caso): el manifiesto anterior coincide" (Test-Manifiesto $DESTINO)
        Comprobar "fallo en el archivo $($caso): se retira la marca" (-not (Test-Path $MARCA))
    }
    Comprobar "caso $($caso): no quedan temporales (.nuevo / .restaurar)" ($temporales -eq 0)
    Remove-Item -LiteralPath $base -Recurse -Force
}
Write-Host "$fallos fallos"
if ($fallos) { exit 1 }
