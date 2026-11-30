# Corre los casos de casos.json contra un modo.exe y compara el codigo de salida.
#   powershell -ExecutionPolicy Bypass -File .\probar-guardia.ps1 -Guardia <ruta a modo.exe> [-Exento]
# Sin -Exento: la carpeta del exe NO debe tener exentos.txt con tu SID (se prueba como un usuario no exento).
# Con -Exento: se espera 0 en todos los casos (el usuario que corre la prueba esta exento).
# Sale con codigo 1 si algun caso no da lo esperado.
param(
    [Parameter(Mandatory = $true)][string]$Guardia,
    [switch]$Exento
)
$ErrorActionPreference = 'Stop'
$casos = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'casos.json') -Raw | ConvertFrom-Json
$fallos = 0
foreach ($c in $casos) {
    if ($c.PSObject.Properties.Name -contains 'texto') { $entrada = [string]$c.texto }
    else { $entrada = $c.entrada | ConvertTo-Json -Compress -Depth 5 }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Guardia
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardError = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $proc.StandardInput.Write($entrada)
    $proc.StandardInput.Close()
    $null = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    $esperado = if ($Exento) { 0 } else { [int]$c.esperado }
    $ok = ($proc.ExitCode -eq $esperado)
    if (-not $ok) { $fallos++ }
    Write-Host ("{0}  salida {1} (esperado {2})  {3}" -f ($(if ($ok) { 'OK   ' } else { 'FALLO' })), $proc.ExitCode, $esperado, $c.caso)
}
Write-Host ("{0} casos, {1} fallos" -f $casos.Count, $fallos)
if ($fallos -gt 0) { exit 1 }
