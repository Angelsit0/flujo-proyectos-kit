# Instala la configuracion gestionada de Claude Code con la guardia "modo" (paso 0, D14).
#
# SE CORRE DESDE LA CUENTA DE ADMINISTRADOR LIMPIA "instalador", NUNCA desde tu usuario: todo lo
# que se ejecuta como administrador dentro de tu usuario hereda su entorno (variables, perfil,
# configuracion de Git, certificados), y un agente que trabajo ahi pudo haberlo alterado. En una
# cuenta nueva, donde nunca corrio un agente, ese entorno esta limpio. El README lo explica paso a paso
# y llama a este script desde el bloque unico de instalacion.
#
#   instalar.ps1 -Commit <SHA de 40> -SidAgentes <SID de agentes> -UsuarioExento '<tu usuario>'
#
# Orden. Hasta el paso 8 no se toca nada de lo instalado. Si la activacion o la verificacion
# fallan, se restaura lo anterior y se verifica la restauracion.
#  1. Entorno: administrador, 64 bits, C:\Program Files protegido, cuenta distinta de la tuya y
#     de 'agentes', una sola instalacion a la vez.
#  2. La copia: en C:\Program Files\flujo-instalador-*, protegida (solo Administradores, SYSTEM y
#     TrustedInstaller pueden escribir), en el commit exacto, sin cambios, y ese commit esta en main.
#  3. 'agentes': existe con ese SID, habilitado y solo en el grupo Usuarios.
#  4. Usuario exento (el tuyo): lo confirmas escribiendo SI.
#  5. Conflictos: ninguna otra politica de Claude (registro HKLM, managed-settings.d) y, si ya hay
#     algo en C:\Program Files\ClaudeCode, tiene que ser una instalacion de este kit, reconocida por
#     su manifiesto y sus hashes. Si no, se detiene sin tocarla.
#  6. Preparacion en una carpeta nueva y protegida: guardia compilada, exentos.txt, JSON, manifiesto.
#  7. Pruebas de la guardia preparada (27 casos, exento y no exento) dentro de la carpeta protegida.
#  8. Respaldo verificado y activacion: primera vez = renombrar la carpeta preparada (atomico);
#     actualizacion = reemplazo atomico archivo por archivo, el JSON al final. Nunca queda sin JSON.
#  9. Verificacion: hashes, dueno y permisos; prueba de la guardia instalada. Si falla, restaura.
param(
    [Parameter(Mandatory = $true)][string]$Commit,
    [Parameter(Mandatory = $true)][string]$SidAgentes,
    [Parameter(Mandatory = $true)][string]$UsuarioExento
)
$ErrorActionPreference = 'Stop'
$env:PSModulePath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\Modules'
Import-Module (Join-Path $env:PSModulePath 'Microsoft.PowerShell.LocalAccounts')
$git = Join-Path $env:ProgramFiles 'Git\cmd\git.exe'
$env:GIT_CONFIG_NOSYSTEM = '1'; $env:GIT_CONFIG_GLOBAL = 'NUL'
$ps = Join-Path $PSHOME 'powershell.exe'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$icacls = Join-Path $env:SystemRoot 'System32\icacls.exe'

$SID_ADMINS = 'S-1-5-32-544'; $SID_USUARIOS = 'S-1-5-32-545'; $SID_SYSTEM = 'S-1-5-18'
$SID_TRUSTEDINSTALLER = 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
# Lista CERRADA: solo estas identidades pueden ser duenas o tener permisos de escritura.
$CONFIABLES = @($SID_ADMINS, $SID_SYSTEM, $SID_TRUSTEDINSTALLER)
$RUTA_GUARDIA = 'C:\Program Files\ClaudeCode\guardias\modo.exe'
$ARCHIVOS = @('guardias\modo.exe', 'guardias\exentos.txt', 'guardias\instalacion.json', 'managed-settings.json')
# Escribir, anexar, crear, atributos, borrar, borrar hijos, cambiar permisos o dueno, genericos.
$BITS_ESCRITURA = 0x2 -bor 0x4 -bor 0x10 -bor 0x40 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000

function Get-Problemas([string]$ruta) {
    $item = Get-Item -LiteralPath $ruta -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return "$ruta es un enlace o punto de reanalisis" }
    $dueno = $item.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($CONFIABLES -notcontains $dueno) { "$ruta : dueno no confiable ($dueno)" }
    foreach ($r in $item.GetAccessControl('Access').GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($r.AccessControlType -ne 'Allow') { continue }
        if ($r.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) { continue }
        if ($CONFIABLES -notcontains $r.IdentityReference.Value -and ([int]$r.FileSystemRights -band $BITS_ESCRITURA)) {
            "$ruta : $($r.IdentityReference.Value) puede escribir ($($r.FileSystemRights))"
        }
    }
}
function Test-Protegido([string]$raiz, [switch]$SoloEste) {
    $todo = @(Get-Item -LiteralPath $raiz -Force)
    if (-not $SoloEste) { $todo += @(Get-ChildItem -LiteralPath $raiz -Recurse -Force) }
    $malos = @($todo | ForEach-Object { Get-Problemas $_.FullName })
    if ($malos.Count -gt 0) { throw ("No es seguro:`n" + ($malos -join "`n")) }
}
# Lo que crea un administrador queda a nombre de SU cuenta y, por CREATOR OWNER, con control total
# para ella. Todo pasa a ser de Administradores y se reponen los permisos heredados.
function Set-Seguro([string]$raiz) {
    & $icacls $raiz /setowner '*S-1-5-32-544' /T /C /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "icacls /setowner fallo en $raiz." }
    & $icacls $raiz /reset /T /C /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "icacls /reset fallo en $raiz." }
}
function Invoke-Git {
    $o = & $git -c "safe.directory=$repo" -C $repo @args
    if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') fallo (codigo $LASTEXITCODE)." }
    $o
}
function Invoke-Pruebas([string]$exe, [switch]$Exento) {
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $aqui 'pruebas\probar-guardia.ps1'), '-Guardia', $exe)
    if ($Exento) { $a += '-Exento' }
    $salida = & $ps @a
    $codigo = $LASTEXITCODE
    $salida | Select-Object -Last 1 | Write-Host
    if ($codigo -ne 0) { throw "La guardia $exe fallo las pruebas$(if ($Exento) { ' como exento' } else { ' como NO exento' })." }
}
function Get-Hash([string]$ruta) { (Get-FileHash -LiteralPath $ruta -Algorithm SHA256).Hash }
function Test-Manifiesto([string]$raiz) {
    # Devuelve $true si $raiz es una instalacion de este kit: exactamente los archivos conocidos y
    # con los hashes de su manifiesto.
    # La base sale de lo que devuelve Windows (ruta larga), no de $raiz (podria ser un nombre corto 8.3).
    $primero = Get-ChildItem -LiteralPath $raiz -Force | Select-Object -First 1
    if (-not $primero) { return $false }
    $base = Split-Path -Parent $primero.FullName
    $hay = @(Get-ChildItem -LiteralPath $raiz -Recurse -Force -File | ForEach-Object { $_.FullName.Substring($base.Length + 1) })
    $dirs = @(Get-ChildItem -LiteralPath $raiz -Recurse -Force -Directory | ForEach-Object { $_.FullName.Substring($base.Length + 1) })
    $hayTexto = (@($hay | Sort-Object) -join '|')
    $esperado = (@($ARCHIVOS | Sort-Object) -join '|')
    if ($hayTexto -ne $esperado) { return $false }
    if ((@($dirs) -join '|') -ne 'guardias') { return $false }
    try { $m = Get-Content -LiteralPath (Join-Path $raiz 'guardias\instalacion.json') -Raw | ConvertFrom-Json } catch { return $false }
    if ($m.kit -ne 'flujo-proyectos-kit') { return $false }
    foreach ($rel in 'guardias\modo.exe', 'guardias\exentos.txt', 'managed-settings.json') {
        if ($m.sha256.$rel -ne (Get-Hash (Join-Path $raiz $rel))) { return $false }
    }
    return $true
}

$prep = $null; $respaldo = $null; $mutex = $null; $tengoMutex = $false
try {
# --- 1. Entorno -------------------------------------------------------------------------------
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abre PowerShell como administrador.' }
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }
if ($env:ProgramFiles -ne 'C:\Program Files') { throw "Program Files esta en $env:ProgramFiles; la configuracion espera C:\Program Files." }
foreach ($h in $git, $ps, $csc, $icacls) { if (-not (Test-Path -LiteralPath $h)) { throw "No se encontro $h." } }
$exento = Get-LocalUser -Name $UsuarioExento -ErrorAction SilentlyContinue
if (-not $exento) { throw "No existe el usuario '$UsuarioExento'." }
$SidExento = $exento.SID.Value
if ($yo.User.Value -eq $SidExento) { throw "Estas en tu usuario personal. Esta instalacion se hace desde la cuenta 'instalador' (ver README)." }
if ($yo.User.Value -eq $SidAgentes) { throw "Estas en el usuario 'agentes'. Esta instalacion se hace desde la cuenta 'instalador'." }
if ($SidExento -eq $SidAgentes) { throw "El usuario exento no puede ser 'agentes'." }
Test-Protegido $env:ProgramFiles -SoloEste
$mutex = New-Object System.Threading.Mutex($false, 'Global\flujo-instalar-claude-gestionado')
try { $tengoMutex = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] {
    $tengoMutex = $true
    throw 'Una instalacion anterior se interrumpio. Revisa C:\Program Files\ClaudeCode* a mano antes de volver a instalar.'
}
if (-not $tengoMutex) { throw 'Ya hay otra instalacion en curso.' }

# --- 2. La copia ------------------------------------------------------------------------------
if ($Commit -notmatch '^[0-9a-f]{40}$') { throw 'Pasa el SHA COMPLETO del commit (40 caracteres, en minusculas).' }
$aqui = $PSScriptRoot
$repo = (Resolve-Path -LiteralPath (Join-Path $aqui '..\..')).Path
if ((Split-Path -Parent $repo) -ne $env:ProgramFiles -or (Split-Path -Leaf $repo) -notlike 'flujo-instalador-*') {
    throw "Corre el instalador desde la copia del README (C:\Program Files\flujo-instalador-...), no desde $repo."
}
Test-Protegido $repo
if ((Invoke-Git rev-parse HEAD).Trim() -ne $Commit) { throw "La copia no esta en $Commit." }
$null = Invoke-Git fsck --full --strict --no-dangling
$null = Invoke-Git update-index -q --really-refresh
& $git -c "safe.directory=$repo" -C $repo diff-index --quiet $Commit --
if ($LASTEXITCODE -ne 0) { throw 'Los archivos de la copia no coinciden con el commit.' }
$sucio = Invoke-Git status --porcelain --ignored
if ($sucio) { throw "La copia tiene archivos cambiados o de mas:`n$sucio" }
if ((Invoke-Git remote get-url origin).Trim() -ne 'https://github.com/Angelsit0/flujo-proyectos-kit.git') { throw 'Origen inesperado.' }
$null = Invoke-Git fetch --quiet origin '+refs/heads/main:refs/remotes/origin/main'
& $git -c "safe.directory=$repo" -C $repo merge-base --is-ancestor $Commit 'refs/remotes/origin/main'
if ($LASTEXITCODE -eq 1) { throw "El commit $Commit no esta en main de GitHub: aprueba y fusiona el PR primero." }
if ($LASTEXITCODE -ne 0) { throw 'git merge-base fallo.' }
Write-Host "Copia protegida y limpia en $Commit, que ya esta en main de GitHub."

# --- 3. Usuario agentes -----------------------------------------------------------------------
$ag = Get-LocalUser -Name 'agentes' -ErrorAction SilentlyContinue
if (-not $ag) { throw "No existe el usuario 'agentes'." }
if ($ag.SID.Value -ne $SidAgentes) { throw "El usuario 'agentes' tiene SID $($ag.SID.Value), no $SidAgentes." }
if (-not $ag.Enabled) { throw "El usuario 'agentes' esta deshabilitado." }
$gruposAg = @(Get-LocalGroup | Where-Object { @(Get-LocalGroupMember -Group $_ | Where-Object { $_.SID.Value -eq $SidAgentes }).Count -gt 0 })
if ($gruposAg.Count -ne 1 -or $gruposAg[0].SID.Value -ne $SID_USUARIOS) {
    throw ("'agentes' debe estar SOLO en Usuarios; esta en: " + (($gruposAg | ForEach-Object { $_.Name }) -join ', '))
}
Write-Host "Usuario 'agentes' verificado ($SidAgentes): estandar, habilitado, solo en Usuarios."

# --- 4. Usuario exento ------------------------------------------------------------------------
Write-Host ''
Write-Host "Usuario que quedara EXENTO (Claude sigue igual que antes para el): $($exento.Name)  [$SidExento]"
if ((Read-Host 'Escribe SI si es tu usuario personal') -cne 'SI') { throw 'Cancelado: no se cambio nada.' }

# --- 5. Conflictos ----------------------------------------------------------------------------
$destino = Join-Path $env:ProgramFiles 'ClaudeCode'
if (Test-Path 'HKLM:\SOFTWARE\Policies\ClaudeCode') { throw 'Ya hay una politica de Claude en el registro (HKLM\SOFTWARE\Policies\ClaudeCode). Se detiene sin tocarla.' }
$hayAnterior = Test-Path -LiteralPath $destino
if ($hayAnterior) {
    Test-Protegido $destino
    if (-not (Test-Manifiesto $destino)) {
        throw "En $destino hay una configuracion que no es una instalacion reconocible de este kit (manifiesto o hashes no coinciden). Se detiene sin tocarla."
    }
    Write-Host 'Hay una instalacion anterior de este kit, reconocida por su manifiesto.'
}

# --- 6. Preparar ------------------------------------------------------------------------------
$prep = Join-Path $env:ProgramFiles ('ClaudeCode.prep-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $prep | Out-Null
Set-Seguro $prep
Test-Protegido $prep
New-Item -ItemType Directory -Path (Join-Path $prep 'guardias') | Out-Null
& $csc -nologo -optimize+ -r:System.Web.Extensions.dll "-out:$prep\guardias\modo.exe" (Join-Path $aqui 'guardias\modo.cs')
if ($LASTEXITCODE -ne 0) { throw 'No se pudo compilar la guardia. No se cambio nada.' }
Set-Content -LiteralPath (Join-Path $prep 'guardias\exentos.txt') -Value $SidExento -Encoding ASCII
Copy-Item -LiteralPath (Join-Path $aqui 'managed-settings.json') -Destination $prep
$cfg = Get-Content -LiteralPath (Join-Path $prep 'managed-settings.json') -Raw | ConvertFrom-Json
$h = @($cfg.hooks.PreToolUse)[0].hooks[0]
if ($h.command -ne $RUTA_GUARDIA -or $h.onFailure -ne 'block' -or @($h.args).Count -lt 1) { throw 'managed-settings.json no apunta a la guardia esperada con args y onFailure: block.' }
$manifiesto = [ordered]@{
    kit = 'flujo-proyectos-kit'; commit = $Commit; instalado = (Get-Date).ToString('s'); exento = $SidExento; agentes = $SidAgentes
    sha256 = [ordered]@{
        'guardias\modo.exe' = Get-Hash (Join-Path $prep 'guardias\modo.exe')
        'guardias\exentos.txt' = Get-Hash (Join-Path $prep 'guardias\exentos.txt')
        'managed-settings.json' = Get-Hash (Join-Path $prep 'managed-settings.json')
    }
}
$manifiesto | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $prep 'guardias\instalacion.json') -Encoding ASCII
Set-Seguro $prep
Test-Protegido $prep

# --- 7. Probar lo preparado (todo dentro de la carpeta protegida) ------------------------------
Invoke-Pruebas (Join-Path $prep 'guardias\modo.exe') -Exento
$sinEx = Join-Path $prep 'sin-exentos'
New-Item -ItemType Directory -Path $sinEx | Out-Null
Copy-Item -LiteralPath (Join-Path $prep 'guardias\modo.exe') -Destination $sinEx
Set-Seguro $prep
Test-Protegido $prep
Invoke-Pruebas (Join-Path $sinEx 'modo.exe')
Remove-Item -LiteralPath $sinEx -Recurse -Force
if (-not (Test-Manifiesto $prep)) { throw 'La carpeta preparada no coincide con su manifiesto.' }

# --- 8. Respaldar y activar -------------------------------------------------------------------
if ($hayAnterior) {
    $respaldo = "$destino.respaldo-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    Copy-Item -LiteralPath $destino -Destination $respaldo -Recurse
    Set-Seguro $respaldo
    if (-not (Test-Manifiesto $respaldo)) { throw 'El respaldo no coincide con la instalacion anterior. No se cambio nada.' }
    Write-Host "Respaldo verificado en $respaldo"
}
function Restore-Anterior {
    Write-Host 'Restaurando lo que habia antes...'
    if ($hayAnterior) {
        foreach ($rel in $ARCHIVOS) {
            $tmp = Join-Path $destino ($rel + '.restaurar')
            Copy-Item -LiteralPath (Join-Path $respaldo $rel) -Destination $tmp -Force
            [IO.File]::Replace($tmp, (Join-Path $destino $rel), $null)
        }
        Set-Seguro $destino
        if (-not (Test-Manifiesto $destino)) { throw "La restauracion no coincide con el respaldo $respaldo. Revisalo a mano." }
        Test-Protegido $destino
        Write-Host "Restaurado y verificado desde $respaldo."
    } elseif (Test-Path -LiteralPath $destino) {
        Remove-Item -LiteralPath $destino -Recurse -Force
        Write-Host 'Se retiro la instalacion nueva; no habia nada antes.'
    }
}
try {
    if (-not $hayAnterior) {
        Move-Item -LiteralPath $prep -Destination $destino   # renombrado atomico en el mismo disco
        $prep = $null
    } else {
        # Reemplazo atomico archivo por archivo; el JSON al final. Nunca queda sin managed-settings.json.
        foreach ($rel in $ARCHIVOS) {
            $tmp = Join-Path $destino ($rel + '.nuevo')
            Copy-Item -LiteralPath (Join-Path $prep $rel) -Destination $tmp -Force
            [IO.File]::Replace($tmp, (Join-Path $destino $rel), $null)
        }
    }
    # --- 9. Verificar lo instalado --------------------------------------------------------------
    Set-Seguro $destino
    Test-Protegido $destino
    if (-not (Test-Manifiesto $destino)) { throw 'Lo instalado no coincide con su manifiesto.' }
    $m = Get-Content -LiteralPath (Join-Path $destino 'guardias\instalacion.json') -Raw | ConvertFrom-Json
    if ($m.commit -ne $Commit) { throw 'El manifiesto instalado no es de este commit.' }
    Invoke-Pruebas $RUTA_GUARDIA -Exento
} catch {
    $motivo = $_.Exception.Message
    Restore-Anterior
    throw "Fallo la activacion; se restauro lo anterior. Motivo: $motivo"
}

Get-ChildItem -LiteralPath $destino -Recurse -File | ForEach-Object { Write-Host ('OK  {0}  {1}' -f $_.FullName, (Get-Hash $_.FullName).Substring(0, 16)) }
Write-Host ''
Write-Host 'Listo. Cierra sesion en esta cuenta, entra con tu usuario y abre una sesion nueva de Claude.'
Write-Host "Para desactivar: borra $destino\managed-settings.json como administrador."
if ($respaldo) { Write-Host "Respaldo de la version anterior: $respaldo" }

} finally {
    if ($prep -and (Test-Path -LiteralPath $prep)) { Remove-Item -LiteralPath $prep -Recurse -Force -ErrorAction SilentlyContinue }
    if ($tengoMutex) { $mutex.ReleaseMutex() }
    if ($mutex) { $mutex.Dispose() }
}
