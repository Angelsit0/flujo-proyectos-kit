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
# En PowerShell 5.1, ConvertFrom-Json emite la lista como UN objeto: se asigna primero y luego se desenvuelve.
$leidos = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'casos.json') -Raw | ConvertFrom-Json
$casos = @($leidos)
# La serie tiene que estar completa: una lista vacia o recortada no puede "pasar".
$MINIMO = 27
if ($casos.Count -lt $MINIMO) { Write-Host "casos.json tiene $($casos.Count) casos; se esperan al menos $MINIMO."; exit 1 }
foreach ($c in $casos) {
    $nombres = @($c.PSObject.Properties.Name)
    # 'esperado' tiene que existir y ser un entero 0 o 2 ([int]$null valdria 0 y pasaria).
    if (-not $c.caso -or $nombres -notcontains 'esperado' -or -not ($c.esperado -is [int] -or $c.esperado -is [long]) -or @(0, 2) -notcontains [int]$c.esperado) {
        Write-Host "Caso mal formado: $($c | ConvertTo-Json -Compress)"; exit 1
    }
    if (($nombres -contains 'entrada') -eq ($nombres -contains 'texto')) { Write-Host "El caso '$($c.caso)' tiene que tener 'entrada' o 'texto' (uno solo)."; exit 1 }
}
if (@($casos | ForEach-Object { $_.caso } | Sort-Object -Unique).Count -ne $casos.Count) { Write-Host 'Hay casos con el mismo nombre.'; exit 1 }
# Los 27 casos obligatorios, por nombre: no basta con tener 27, tienen que ser estos.
$OBLIGATORIOS = @(
    'default + Read',
    'acceptEdits + Edit',
    'plan + Bash ls',
    'auto + Read',
    'bypassPermissions + Read',
    'dontAsk + Read',
    'DEFAULT en mayusculas',
    'modo vacio',
    'sin permission_mode',
    'sin tool_name',
    'JSON roto',
    'entrada vacia',
    'Bash gh pr merge',
    'Bash cd && gh pr review',
    'PowerShell gh auth login',
    'Bash gh.exe pr merge',
    'Bash docker ps',
    'PowerShell & docker.exe run',
    'PowerShell ruta completa docker.exe',
    'Bash /usr/bin/docker',
    'Bash ruta Windows de gh',
    'Bash wsl -d Ubuntu',
    'Bash (podman ps)',
    'Bash sin command',
    'Bash gh pr view (permitido)',
    'Bash cat Dockerfile (permitido)',
    'Bash flujo probar (permitido)'
)
$faltan = @($OBLIGATORIOS | Where-Object { @($casos | ForEach-Object { $_.caso }) -notcontains $_ })
if ($faltan.Count -gt 0) { Write-Host ('Faltan casos obligatorios: ' + ($faltan -join '; ')); exit 1 }
if (@($casos | Where-Object { [int]$_.esperado -eq 2 }).Count -lt 20) { Write-Host 'Faltan casos que deben bloquear.'; exit 1 }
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
