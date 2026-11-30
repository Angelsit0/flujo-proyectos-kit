# Instala la configuracion gestionada de Claude Code con la guardia "modo" (paso 0, D14).
#
# Se corre SOLO siguiendo el README: como administrador, en un PowerShell SIN perfil, desde la
# copia limpia que el README descarga en C:\Program Files\flujo-instalador-<sha>, con TODAS las
# sesiones de Claude, Codex y Orca de tu usuario cerradas.
#
#   instalar.ps1 -Commit <SHA completo de 40 caracteres> -SidAgentes <SID que mostro crear-usuario-agentes.ps1>
#
# Orden. Hasta el paso 8 no se toca nada de lo instalado. Si la activacion o la verificacion
# fallan, se restaura automaticamente lo que habia antes.
#  1. Entorno: administrador, 64 bits, C:\Program Files, una sola instalacion a la vez.
#  2. La copia: dentro de C:\Program Files, protegida (solo administradores pueden escribir),
#     limpia, en el commit exacto, con origen GitHub, y ese commit ya esta en main (aprobado).
#  3. El usuario 'agentes': existe con ese SID, habilitado y solo en el grupo Usuarios.
#  4. Tu confirmacion de que el usuario EXENTO es tu usuario personal.
#  5. Conflictos: no hay otra politica de Claude (registro HKLM, managed-settings.d, archivos
#     ajenos en C:\Program Files\ClaudeCode). Si la hay, se detiene sin tocarla.
#  6. Preparacion en una carpeta nueva y protegida de C:\Program Files: compila la guardia,
#     escribe exentos.txt, copia el JSON y verifica que apunte a la ruta final.
#  7. Prueba la guardia preparada con los 27 casos, como exento y como no exento, sin salir
#     de la carpeta protegida.
#  8. Respalda (copia) lo instalado y activa: guardia y exentos primero, managed-settings.json al final.
#  9. Verifica: hashes, permisos de escritura (incluido 'agentes') y propietario; prueba la
#     guardia instalada. Si algo falla, restaura lo anterior.
param(
    [Parameter(Mandatory = $true)][string]$Commit,
    [Parameter(Mandatory = $true)][string]$SidAgentes
)
$ErrorActionPreference = 'Stop'
# Solo modulos del sistema: un modulo plantado en Documentos no se carga como administrador.
$env:PSModulePath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\Modules'
Import-Module (Join-Path $env:PSModulePath 'Microsoft.PowerShell.LocalAccounts')
# Git del sistema, ignorando cualquier configuracion de usuario o del sistema.
$git = Join-Path $env:ProgramFiles 'Git\cmd\git.exe'
$env:GIT_CONFIG_NOSYSTEM = '1'
$env:GIT_CONFIG_GLOBAL = 'NUL'
$ps = Join-Path $PSHOME 'powershell.exe'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$icacls = Join-Path $env:SystemRoot 'System32\icacls.exe'

$SID_ADMINS = 'S-1-5-32-544'; $SID_USUARIOS = 'S-1-5-32-545'
$PROPIETARIOS_OK = @($SID_ADMINS, 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464')
$RUTA_GUARDIA = 'C:\Program Files\ClaudeCode\guardias\modo.exe'
# Derechos que permiten cambiar un archivo o carpeta: escribir, anexar, crear, atributos,
# borrar, borrar hijos, cambiar permisos o propietario, y los genericos de escritura/total.
$BITS_ESCRITURA = 0x2 -bor 0x4 -bor 0x10 -bor 0x40 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000

# safe.directory por linea de comandos: la copia es de Administradores, no de tu usuario.
function Invoke-GitSalida {
    $o = & $git -c "safe.directory=$repo" -C $repo @args
    if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') fallo (codigo $LASTEXITCODE)." }
    $o
}

function Get-Problemas([string]$ruta, [string[]]$sidsProhibidos) {
    $item = Get-Item -LiteralPath $ruta -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return "$ruta es un enlace o punto de reanalisis" }
    $acl = $item.GetAccessControl('Access')
    $dueno = $item.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($PROPIETARIOS_OK -notcontains $dueno) { "$ruta : propietario no confiable ($dueno)" }
    foreach ($r in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($r.AccessControlType -ne 'Allow') { continue }
        if ($r.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) { continue }
        if ($sidsProhibidos -contains $r.IdentityReference.Value -and ([int]$r.FileSystemRights -band $BITS_ESCRITURA)) {
            "$ruta : $($r.IdentityReference.Value) puede escribir ($($r.FileSystemRights))"
        }
    }
}
function Test-Protegido([string]$raiz, [string[]]$sidsProhibidos) {
    $todo = @(Get-Item -LiteralPath $raiz -Force) + @(Get-ChildItem -LiteralPath $raiz -Recurse -Force)
    $malos = @($todo | ForEach-Object { Get-Problemas $_.FullName $sidsProhibidos })
    if ($malos.Count -gt 0) { throw ("No es seguro:`n" + ($malos -join "`n")) }
}
# En Windows, lo que crea un administrador queda a nombre de SU usuario y, por "CREATOR OWNER",
# con control total para el: un proceso NO elevado de ese usuario podria cambiarlo. Por eso todo
# pasa a ser de Administradores y se reponen los permisos heredados de C:\Program Files.
function Set-Seguro([string]$raiz) {
    & $icacls $raiz /setowner '*S-1-5-32-544' /T /C /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "icacls /setowner fallo en $raiz." }
    & $icacls $raiz /reset /T /C /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "icacls /reset fallo en $raiz." }
}
function Invoke-Pruebas([string]$exe, [switch]$Exento) {
    $argumentos = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $aqui 'pruebas\probar-guardia.ps1'), '-Guardia', $exe)
    if ($Exento) { $argumentos += '-Exento' }
    & $ps @argumentos | Select-Object -Last 1 | Write-Host
    if ($LASTEXITCODE -ne 0) { throw "La guardia $exe fallo las pruebas$(if ($Exento) { ' como exento' } else { ' como NO exento' })." }
}

# --- 1. Entorno -----------------------------------------------------------------------------
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abre PowerShell como administrador.' }
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }
if ($env:ProgramFiles -ne 'C:\Program Files') { throw "Program Files esta en $env:ProgramFiles; la configuracion espera C:\Program Files." }
foreach ($h in $git, $ps, $csc, $icacls) { if (-not (Test-Path -LiteralPath $h)) { throw "No se encontro $h." } }
$mutex = New-Object System.Threading.Mutex($false, 'Global\flujo-instalar-claude-gestionado')
if (-not $mutex.WaitOne(0)) { throw 'Ya hay otra instalacion en curso.' }
try {

# --- 2. La copia ----------------------------------------------------------------------------
if ($Commit -notmatch '^[0-9a-f]{40}$') { throw 'Pasa el SHA COMPLETO del commit (40 caracteres, en minusculas).' }
$aqui = $PSScriptRoot
$repo = (Resolve-Path -LiteralPath (Join-Path $aqui '..\..')).Path
$padre = Split-Path -Parent $repo
if ($padre -ne $env:ProgramFiles -or (Split-Path -Leaf $repo) -notlike 'flujo-instalador-*') {
    throw "Corre el instalador desde la copia limpia del README (C:\Program Files\flujo-instalador-...), no desde $repo."
}
# Nadie salvo Administradores/SYSTEM puede escribir: ni Usuarios, ni Todos, ni 'agentes',
# ni tu propio usuario SIN elevar (un proceso normal tuyo no puede cambiar lo instalado).
$prohibidosBase = @($SID_USUARIOS, 'S-1-5-11', 'S-1-1-0', 'S-1-5-4', $SidAgentes, $yo.User.Value)
Test-Protegido $repo $prohibidosBase
$head = Invoke-GitSalida rev-parse HEAD
if ($head.Trim() -ne $Commit) { throw "La copia esta en $head y no en $Commit." }
$null = Invoke-GitSalida fsck --full --strict --no-dangling
& $git -c "safe.directory=$repo" -C $repo update-index --really-refresh *> $null
& $git -c "safe.directory=$repo" -C $repo diff-index --quiet $Commit --
if ($LASTEXITCODE -ne 0) { throw 'Los archivos de la copia no coinciden con el commit.' }
$sucio = Invoke-GitSalida status --porcelain --ignored
if ($sucio) { throw "La copia tiene archivos cambiados o de mas:`n$sucio" }
$origen = Invoke-GitSalida remote get-url origin
if ($origen.Trim() -ne 'https://github.com/Angelsit0/flujo-proyectos-kit.git') { throw "Origen inesperado: $origen" }
$null = Invoke-GitSalida fetch --quiet origin '+refs/heads/main:refs/remotes/origin/main'
& $git -c "safe.directory=$repo" -C $repo merge-base --is-ancestor $Commit 'refs/remotes/origin/main'
if ($LASTEXITCODE -eq 1) { throw "El commit $Commit no esta en main de GitHub: aprueba y fusiona el PR primero." }
if ($LASTEXITCODE -ne 0) { throw 'git merge-base fallo.' }
Write-Host "Copia protegida y limpia en $Commit, que ya esta en main de GitHub."

# --- 3. Usuario agentes ---------------------------------------------------------------------
$ag = Get-LocalUser -Name 'agentes' -ErrorAction SilentlyContinue
if (-not $ag) { throw "No existe el usuario 'agentes': corre primero crear-usuario-agentes.ps1." }
if ($ag.SID.Value -ne $SidAgentes) { throw "El usuario 'agentes' tiene SID $($ag.SID.Value), no $SidAgentes." }
if (-not $ag.Enabled) { throw "El usuario 'agentes' esta deshabilitado." }
$gruposAg = @(Get-LocalGroup | Where-Object { @(Get-LocalGroupMember -Group $_ | Where-Object { $_.SID.Value -eq $SidAgentes }).Count -gt 0 })
if ($gruposAg.Count -ne 1 -or $gruposAg[0].SID.Value -ne $SID_USUARIOS) {
    throw ("'agentes' debe estar SOLO en Usuarios; esta en: " + (($gruposAg | ForEach-Object { $_.Name }) -join ', '))
}
Write-Host "Usuario 'agentes' verificado ($SidAgentes): estandar, habilitado, solo en Usuarios."

# --- 4. Usuario exento ----------------------------------------------------------------------
if ($yo.User.Value -eq $SidAgentes) { throw 'Estas como el usuario agentes: corre esto con TU usuario personal.' }
Write-Host ''
Write-Host "Usuario que quedara EXENTO (Claude sigue igual que antes para el): $($yo.Name)  [$($yo.User.Value)]"
if ((Read-Host 'Escribe SI si es tu usuario personal') -cne 'SI') { throw 'Cancelado: no se cambio nada.' }

# --- 5. Conflictos --------------------------------------------------------------------------
$destino = Join-Path $env:ProgramFiles 'ClaudeCode'
if (Test-Path 'HKLM:\SOFTWARE\Policies\ClaudeCode') { throw 'Ya hay una politica de Claude en el registro (HKLM\SOFTWARE\Policies\ClaudeCode). Se detiene sin tocarla.' }
if (Test-Path -LiteralPath (Join-Path $destino 'managed-settings.d')) { throw 'Ya existe managed-settings.d. Se detiene sin tocarlo.' }
$conocidos = @('managed-settings.json', 'guardias', 'guardias\modo.exe', 'guardias\exentos.txt')
if (Test-Path -LiteralPath $destino) {
    Test-Protegido $destino $prohibidosBase
    $ajenos = @(Get-ChildItem -LiteralPath $destino -Recurse -Force | ForEach-Object { $_.FullName.Substring($destino.Length + 1) } | Where-Object { $conocidos -notcontains $_ })
    if ($ajenos.Count -gt 0) { throw ("En $destino hay archivos que no son de este instalador: " + ($ajenos -join ', ') + '. Se detiene sin tocarlos.') }
}

# --- 6. Preparar ----------------------------------------------------------------------------
$prep = Join-Path $env:ProgramFiles ('ClaudeCode.prep-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $prep 'guardias') | Out-Null
Set-Seguro $prep
Test-Protegido $prep $prohibidosBase
& $csc -nologo -optimize+ -r:System.Web.Extensions.dll "-out:$prep\guardias\modo.exe" (Join-Path $aqui 'guardias\modo.cs')
if ($LASTEXITCODE -ne 0) { throw 'No se pudo compilar la guardia. No se cambio nada.' }
Set-Content -LiteralPath (Join-Path $prep 'guardias\exentos.txt') -Value $yo.User.Value -Encoding ASCII
Copy-Item -LiteralPath (Join-Path $aqui 'managed-settings.json') -Destination $prep
$cfg = Get-Content -LiteralPath (Join-Path $prep 'managed-settings.json') -Raw | ConvertFrom-Json
$h = @($cfg.hooks.PreToolUse)[0].hooks[0]
if ($h.command -ne $RUTA_GUARDIA -or $h.onFailure -ne 'block' -or @($h.args).Count -lt 1) { throw 'managed-settings.json no apunta a la guardia esperada con args y onFailure: block.' }
Set-Seguro $prep

# --- 7. Probar lo preparado (todo dentro de la carpeta protegida) ----------------------------
Invoke-Pruebas (Join-Path $prep 'guardias\modo.exe') -Exento
New-Item -ItemType Directory -Path (Join-Path $prep 'sin-exentos') | Out-Null
Copy-Item -LiteralPath (Join-Path $prep 'guardias\modo.exe') -Destination (Join-Path $prep 'sin-exentos')
Set-Seguro $prep
Invoke-Pruebas (Join-Path $prep 'sin-exentos\modo.exe')
Remove-Item -LiteralPath (Join-Path $prep 'sin-exentos') -Recurse -Force
Test-Protegido $prep $prohibidosBase

# --- 8. Respaldar y activar -----------------------------------------------------------------
$respaldo = $null
if (Test-Path -LiteralPath $destino) {
    $respaldo = "$destino.respaldo-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item -LiteralPath $destino -Destination $respaldo -Recurse
    Set-Seguro $respaldo
    Write-Host "Instalacion anterior respaldada (copia) en $respaldo"
}
function Restore-Anterior {
    Write-Host 'Restaurando lo que habia antes...'
    if (Test-Path -LiteralPath (Join-Path $destino 'managed-settings.json')) { Remove-Item -LiteralPath (Join-Path $destino 'managed-settings.json') -Force }
    if (Test-Path -LiteralPath $destino) { Remove-Item -LiteralPath $destino -Recurse -Force }
    if ($respaldo) { Copy-Item -LiteralPath $respaldo -Destination $destino -Recurse }
}
try {
    if (Test-Path -LiteralPath (Join-Path $destino 'managed-settings.json')) {
        # Mientras se cambia la guardia, la configuracion anterior no apunta a un exe a medio copiar.
        Remove-Item -LiteralPath (Join-Path $destino 'managed-settings.json') -Force
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $destino 'guardias') | Out-Null
    Copy-Item -LiteralPath (Join-Path $prep 'guardias\modo.exe') -Destination (Join-Path $destino 'guardias\modo.exe') -Force
    Copy-Item -LiteralPath (Join-Path $prep 'guardias\exentos.txt') -Destination (Join-Path $destino 'guardias\exentos.txt') -Force
    Copy-Item -LiteralPath (Join-Path $prep 'managed-settings.json') -Destination (Join-Path $destino 'managed-settings.json') -Force
    Set-Seguro $destino

    # --- 9. Verificar lo instalado ------------------------------------------------------------
    foreach ($rel in 'guardias\modo.exe', 'guardias\exentos.txt', 'managed-settings.json') {
        if ((Get-FileHash -LiteralPath (Join-Path $prep $rel)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $destino $rel)).Hash) { throw "La copia instalada de $rel no coincide." }
    }
    if (-not (Test-Path -LiteralPath $RUTA_GUARDIA)) { throw "No existe $RUTA_GUARDIA." }
    Test-Protegido $destino $prohibidosBase
    Get-Problemas $env:ProgramFiles $prohibidosBase | ForEach-Object { throw "C:\Program Files no es seguro: $_" }
    Invoke-Pruebas $RUTA_GUARDIA -Exento
} catch {
    Restore-Anterior
    throw "Fallo la activacion; se restauro lo anterior. Motivo: $($_.Exception.Message)"
}
Remove-Item -LiteralPath $prep -Recurse -Force

Get-ChildItem -LiteralPath $destino -Recurse -File | ForEach-Object {
    Write-Host ("OK  {0}  {1}" -f $_.FullName, (Get-FileHash -LiteralPath $_.FullName).Hash.Substring(0, 16))
}
Write-Host ''
Write-Host 'Listo. Cierra TODAS las sesiones de Claude Code (tambien las de Orca) y abre una nueva.'
Write-Host "Para desactivar: borra $destino\managed-settings.json como administrador."
if ($respaldo) { Write-Host "Para volver a lo anterior: copia $respaldo de vuelta a $destino." }
Write-Host "Ya puedes borrar la copia de instalacion: Remove-Item -Recurse -Force '$repo'"

} finally {
    if ($prep -and (Test-Path -LiteralPath $prep)) { Remove-Item -LiteralPath $prep -Recurse -Force -ErrorAction SilentlyContinue }
    $mutex.ReleaseMutex(); $mutex.Dispose()
}
