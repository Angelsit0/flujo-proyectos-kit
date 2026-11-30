# Instala la configuracion gestionada de Claude Code (paso 0, punto 8).
# Correr en PowerShell COMO ADMINISTRADOR, desde esta carpeta, con TU usuario personal:
#   powershell -ExecutionPolicy Bypass -File .\instalar.ps1
# 1. Compila la guardia desde guardias\modo.cs con el compilador de C# que trae Windows.
# 2. Copia todo a C:\Program Files\ClaudeCode, donde solo un administrador puede escribir.
# 3. Anota tu usuario como exento: tus sesiones de Claude siguen igual que antes.
$ErrorActionPreference = 'Stop'
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error 'Abre PowerShell como administrador y vuelve a correr este script.'
}
$origen   = $PSScriptRoot
$destino  = 'C:\Program Files\ClaudeCode'
$guardias = Join-Path $destino 'guardias'
New-Item -ItemType Directory -Force -Path $guardias | Out-Null

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $csc -nologo -optimize+ -r:System.Web.Extensions.dll "-out:$guardias\modo.exe" (Join-Path $origen 'guardias\modo.cs')
if ($LASTEXITCODE -ne 0) { Write-Error 'No se pudo compilar la guardia.' }

Copy-Item -LiteralPath (Join-Path $origen 'managed-settings.json') -Destination $destino -Force
Set-Content -LiteralPath (Join-Path $guardias 'exentos.txt') -Value $yo.User.Value -Encoding ASCII

Write-Host "Usuario exento: $($yo.Name)  ($($yo.User.Value))"
Write-Host "Si ese no es tu usuario personal, avisa antes de seguir."
Get-ChildItem $destino -Recurse -File | ForEach-Object { Write-Host ("OK  " + $_.FullName) }
Write-Host ''
Write-Host 'Listo. Cierra TODAS las sesiones de Claude Code (tambien las de Orca) y abre una nueva.'
