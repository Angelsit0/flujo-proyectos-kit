# Instala la configuración gestionada de Claude Code (paso 0, punto 8).
# Se corre en PowerShell COMO ADMINISTRADOR, desde esta carpeta:
#   powershell -ExecutionPolicy Bypass -File .\instalar.ps1
# Copia los dos archivos a C:\Program Files\ClaudeCode, donde solo un administrador
# puede escribir: ni los agentes ni tu usuario normal pueden cambiarlos.
$ErrorActionPreference = 'Stop'
$esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $esAdmin) { Write-Error 'Abre PowerShell como administrador y vuelve a correr este script.' }

$origen  = $PSScriptRoot
$destino = 'C:\Program Files\ClaudeCode'
New-Item -ItemType Directory -Force -Path (Join-Path $destino 'guardias') | Out-Null
Copy-Item -LiteralPath (Join-Path $origen 'managed-settings.json') -Destination $destino -Force
Copy-Item -LiteralPath (Join-Path $origen 'guardias\modo.ps1') -Destination (Join-Path $destino 'guardias') -Force

foreach ($rel in 'managed-settings.json', 'guardias\modo.ps1') {
    $a = (Get-FileHash -LiteralPath (Join-Path $origen $rel)).Hash
    $b = (Get-FileHash -LiteralPath (Join-Path $destino $rel)).Hash
    if ($a -ne $b) { Write-Error "La copia de $rel no coincide." }
    Write-Host "OK  $rel  $b"
}
Write-Host ''
Write-Host 'Listo. Cierra TODAS las sesiones de Claude Code (tambien las de Orca) y abre una nueva.'
