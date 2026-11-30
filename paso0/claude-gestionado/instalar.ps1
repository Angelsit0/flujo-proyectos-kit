# Instala la configuracion gestionada de Claude Code con la guardia "modo" (paso 0, D14).
#
# SE CORRE DESDE LA CUENTA DE ADMINISTRADOR LIMPIA "instalador", nunca desde tu usuario: lo que se
# ejecuta como administrador dentro de tu usuario hereda su entorno (variables como COR_PROFILER,
# perfil, configuracion de Git), y un agente que trabajo ahi pudo alterarlo. El README lo explica.
#
#   instalar.ps1 -Commit <SHA de 40> -UsuarioExento '<tu usuario>' -SoloVerificar
#       Solo comprueba la cuenta, la carpeta y la copia (pasos 1 y 2). El bloque del README lo
#       corre ANTES de crear 'agentes'. Actualiza metadatos de Git del clon (indice y origin/main)
#       y lo vuelve a proteger, pero no toca cuentas ni politicas.
#   instalar.ps1 -Commit <SHA de 40> -UsuarioExento '<tu usuario>' -SidAgentes <SID de agentes>
#       Instala.
#
# Orden. Hasta el paso 8 no se toca nada de lo instalado. Si la activacion o la verificacion
# fallan, se restaura lo anterior y se compara con los hashes que tenia.
#  1. Entorno: la cuenta LOCAL 'instalador' (por SID), administrador, 64 bits, C:\Program Files
#     protegido, sin una instalacion interrumpida pendiente, una sola instalacion a la vez.
#  2. La copia: en C:\Program Files\flujo-instalador-*, en el commit exacto, sin cambios, ese commit
#     ya esta en main, y al final protegida (solo Administradores, SYSTEM y TrustedInstaller).
#  3. 'agentes': existe con ese SID, habilitado y solo en el grupo Usuarios.
#  4. Usuario exento (el tuyo): lo confirmas escribiendo SI.
#  5. Conflictos: ninguna otra politica de Claude. Lo que ya haya en C:\Program Files\ClaudeCode
#     tiene que ser una instalacion de este kit, reconocida por su manifiesto y sus hashes.
#  6. Preparacion en una carpeta nueva y protegida: guardia, exentos.txt, JSON y manifiesto.
#  7. Pruebas de la guardia preparada: como NO exento (instalador no esta exenta) y, con una copia
#     aparte que exime a instalador, el camino exento. Tu exencion real se prueba en tu usuario.
#  8. Respaldo verificado; DESPUES la marca de instalacion en curso (con la ruta del respaldo) y
#     la activacion (Invoke-Activacion): primera vez = renombrar la carpeta preparada (atomico);
#     actualizacion = reemplazo atomico archivo por archivo, el JSON al final.
#  9. Verificacion: manifiesto, duenos y permisos, y prueba de la guardia instalada. Si algo falla,
#     Restore-Anterior restaura y compara con los hashes anteriores; la marca solo se borra si cuadra.
param(
    [Parameter(Mandatory = $true)][string]$Commit,
    [Parameter(Mandatory = $true)][string]$UsuarioExento,
    [string]$SidAgentes = '',
    [switch]$SoloVerificar
)
$ErrorActionPreference = 'Stop'
$env:PSModulePath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\Modules'
Import-Module (Join-Path $env:PSModulePath 'Microsoft.PowerShell.LocalAccounts')
$git = Join-Path $env:ProgramFiles 'Git\cmd\git.exe'
$env:GIT_CONFIG_NOSYSTEM = '1'; $env:GIT_CONFIG_GLOBAL = 'NUL'
$ps = Join-Path $PSHOME 'powershell.exe'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$icacls = Join-Path $env:SystemRoot 'System32\icacls.exe'
$SIN_RESPALDO = [System.Management.Automation.Language.NullString]::Value   # $null llega como "" a .NET

$SID_ADMINS = 'S-1-5-32-544'; $SID_USUARIOS = 'S-1-5-32-545'; $SID_SYSTEM = 'S-1-5-18'
$SID_TRUSTEDINSTALLER = 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
# Lista CERRADA: solo estas identidades pueden ser duenas o tener permisos de escritura.
# S-1-3-4 = OWNER RIGHTS: una ACE para "el dueno"; como el dueno ya tiene que ser de esta lista, es de confianza.
$DUENOS = @($SID_ADMINS, $SID_SYSTEM, $SID_TRUSTEDINSTALLER)   # los unicos duenos admitidos
$CONFIABLES = $DUENOS + 'S-1-3-4'   # quien puede tener permisos de escritura
$DESTINO = 'C:\Program Files\ClaudeCode'
$MARCA = 'C:\Program Files\ClaudeCode.instalando'
$RUTA_GUARDIA = 'C:\Program Files\ClaudeCode\guardias\modo.exe'
$ARCHIVOS = @('guardias\modo.exe', 'guardias\exentos.txt', 'guardias\instalacion.json', 'managed-settings.json')
$PATRON_SID = '^S-1-5-21-\d+-\d+-\d+-\d+$'
# Escribir, anexar, crear, atributos, borrar, borrar hijos, cambiar permisos o dueno, genericos.
$BITS_ESCRITURA = 0x2 -bor 0x4 -bor 0x10 -bor 0x40 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000

function Get-Problemas([string]$ruta) {
    $item = Get-Item -LiteralPath $ruta -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return "$ruta es un enlace o punto de reanalisis" }
    $dueno = $item.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($DUENOS -notcontains $dueno) { "$ruta : dueno no confiable ($dueno)" }
    foreach ($r in $item.GetAccessControl('Access').GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($r.AccessControlType -ne 'Allow') { continue }
        if ($r.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) { continue }
        if ($CONFIABLES -notcontains $r.IdentityReference.Value -and ([int]$r.FileSystemRights -band $BITS_ESCRITURA)) {
            "$ruta : $($r.IdentityReference.Value) puede escribir ($($r.FileSystemRights))"
        }
    }
}
# Lo que HEREDARA lo que se cree dentro de $ruta (ACE heredables, incluidas las InheritOnly).
# CREATOR OWNER (S-1-3-0) pasa al dueno, que Set-Seguro deja en Administradores.
function Get-ProblemasHerencia([string]$ruta) {
    foreach ($r in (Get-Item -LiteralPath $ruta -Force).GetAccessControl('Access').GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($r.AccessControlType -eq 'Allow' -and [int]$r.InheritanceFlags -ne 0 -and @($CONFIABLES + 'S-1-3-0') -notcontains $r.IdentityReference.Value -and ([int]$r.FileSystemRights -band $BITS_ESCRITURA)) {
            "$ruta : $($r.IdentityReference.Value) podria escribir en lo que se cree adentro ($($r.FileSystemRights))"
        }
    }
}
function Test-Herencia([string]$ruta) {
    $malos = @(Get-ProblemasHerencia $ruta)
    if ($malos.Count -gt 0) { throw ("Heredaria permisos inseguros:`n" + ($malos -join "`n")) }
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
function Get-Hashes([string]$raiz) { $h = @{}; foreach ($rel in $ARCHIVOS) { $h[$rel] = Get-Hash (Join-Path $raiz $rel) }; $h }
function Test-MismosHashes([string]$raiz, $esperados) {
    foreach ($rel in $ARCHIVOS) {
        $f = Join-Path $raiz $rel
        if (-not (Test-Path -LiteralPath $f) -or (Get-Hash $f) -ne $esperados[$rel]) { return $false }
    }
    return $true
}
function Test-Manifiesto([string]$raiz) {
    # $true si $raiz es una instalacion de este kit: exactamente los archivos conocidos, un manifiesto
    # completo, los hashes que declara y un exentos.txt con UNA sola linea igual al SID del manifiesto.
    $primero = Get-ChildItem -LiteralPath $raiz -Force | Select-Object -First 1
    if (-not $primero) { return $false }
    $base = Split-Path -Parent $primero.FullName   # ruta larga, aunque $raiz venga en forma 8.3
    $hay = @(Get-ChildItem -LiteralPath $raiz -Recurse -Force -File | ForEach-Object { $_.FullName.Substring($base.Length + 1) })
    $dirs = @(Get-ChildItem -LiteralPath $raiz -Recurse -Force -Directory | ForEach-Object { $_.FullName.Substring($base.Length + 1) })
    if ((@($hay | Sort-Object) -join '|') -ne (@($ARCHIVOS | Sort-Object) -join '|')) { return $false }
    if ((@($dirs) -join '|') -ne 'guardias') { return $false }
    try { $m = Get-Content -LiteralPath (Join-Path $raiz 'guardias\instalacion.json') -Raw | ConvertFrom-Json } catch { return $false }
    # Todos los campos tienen que ser TEXTO: con -ne, un booleano true a la izquierda "igualaria" cualquier valor.
    foreach ($campo in 'kit', 'commit', 'exento') { if (-not ($m.$campo -is [string])) { return $false } }
    if ($m.kit -cne 'flujo-proyectos-kit' -or $m.commit -cnotmatch '^[0-9a-f]{40}$' -or $m.exento -notmatch $PATRON_SID) { return $false }
    foreach ($rel in 'guardias\modo.exe', 'guardias\exentos.txt', 'managed-settings.json') {
        $declarado = $m.sha256.$rel
        if (-not ($declarado -is [string]) -or $declarado -cne (Get-Hash (Join-Path $raiz $rel))) { return $false }
    }
    $lineas = @(Get-Content -LiteralPath (Join-Path $raiz 'guardias\exentos.txt') | Where-Object { $_.Trim() })
    if ($lineas.Count -ne 1 -or $lineas[0].Trim() -cne $m.exento) { return $false }
    return $true
}
function Remove-Temporales([string]$raiz) {
    Get-ChildItem -LiteralPath $raiz -Recurse -Force -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like '*.nuevo' -or $_.Name -like '*.restaurar' } | Remove-Item -Force
}
# Activacion: la primera vez se renombra la carpeta preparada (atomico en el mismo disco); en una
# actualizacion se reemplaza archivo por archivo con [IO.File]::Replace (atomico), el JSON al final,
# asi que nunca queda sin managed-settings.json. La usan el instalador y probar-actualizacion.ps1.
function Invoke-Activacion([string]$origen, [bool]$hayAnterior) {
    if (-not $hayAnterior) {
        Move-Item -LiteralPath $origen -Destination $DESTINO
        return
    }
    foreach ($rel in $ARCHIVOS) {
        $tmp = Join-Path $DESTINO ($rel + '.nuevo')
        Copy-Item -LiteralPath (Join-Path $origen $rel) -Destination $tmp -Force
        [IO.File]::Replace($tmp, (Join-Path $DESTINO $rel), $SIN_RESPALDO)
    }
}
# Restauracion tras un fallo de activacion o verificacion. Usa $DESTINO, $MARCA, $hayAnterior,
# $respaldo y $hashesAnteriores del ambito del script. Solo borra la marca si lo restaurado coincide
# con los hashes anteriores; si no, la deja puesta y lanza un error.
function Restore-Anterior {
    Write-Host 'Restaurando lo que habia antes...'
    if ($hayAnterior) {
        Remove-Temporales $DESTINO
        foreach ($rel in $ARCHIVOS) {
            $tmp = Join-Path $DESTINO ($rel + '.restaurar')
            Copy-Item -LiteralPath (Join-Path $respaldo $rel) -Destination $tmp -Force
            [IO.File]::Replace($tmp, (Join-Path $DESTINO $rel), $SIN_RESPALDO)
        }
        Remove-Temporales $DESTINO
        Set-Seguro $DESTINO
        Test-Protegido $DESTINO
        if (-not (Test-MismosHashes $DESTINO $hashesAnteriores) -or -not (Test-Manifiesto $DESTINO)) {
            throw "La restauracion no coincide con lo que habia. Revisa $DESTINO y $respaldo a mano (la marca $MARCA queda puesta)."
        }
        Write-Host "Restaurado y verificado: coincide con lo que habia antes ($respaldo)."
    } elseif (Test-Path -LiteralPath $DESTINO) {
        Remove-Item -LiteralPath $DESTINO -Recurse -Force
        Write-Host 'Se retiro la instalacion nueva; no habia nada antes.'
    }
    Remove-Item -LiteralPath $MARCA -Force
}

$prep = $null; $respaldo = $null; $mutex = $null; $tengoMutex = $false
try {
# --- 1. Entorno -------------------------------------------------------------------------------
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
$cuentaInstalador = Get-LocalUser -Name 'instalador' -ErrorAction SilentlyContinue
if (-not $cuentaInstalador -or $yo.User.Value -ne $cuentaInstalador.SID.Value) {
    throw "Esta instalacion se hace desde la cuenta LOCAL 'instalador' (estas como $($yo.Name)). Ver README."
}
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abre PowerShell como administrador.' }
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }
if ($env:ProgramFiles -ne 'C:\Program Files') { throw "Program Files esta en $env:ProgramFiles; la configuracion espera C:\Program Files." }
foreach ($h in $git, $ps, $csc, $icacls) { if (-not (Test-Path -LiteralPath $h)) { throw "No se encontro $h." } }
$exento = Get-LocalUser -Name $UsuarioExento -ErrorAction SilentlyContinue
if (-not $exento) { throw "No existe el usuario '$UsuarioExento'." }
$SidExento = $exento.SID.Value
if ($SidExento -notmatch $PATRON_SID) { throw "El SID de '$UsuarioExento' ($SidExento) no es de una cuenta de usuario." }
if ($SidExento -eq $yo.User.Value) { throw 'El usuario exento no puede ser la cuenta instalador.' }
Test-Protegido $env:ProgramFiles -SoloEste
Test-Herencia $env:ProgramFiles
$mutex = New-Object System.Threading.Mutex($false, 'Global\flujo-instalar-claude-gestionado')
try { $tengoMutex = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $tengoMutex = $true }
if (-not $tengoMutex) { throw 'Ya hay otra instalacion en curso.' }
if (Test-Path -LiteralPath $MARCA) {
    throw ("Una instalacion anterior se interrumpio (existe $MARCA; dentro dice que respaldo uso). " +
           'Sigue la seccion "Si una instalacion quedo a medias" del README antes de volver a instalar.')
}
# Una marca temporal sin renombrar significa que se corto ANTES de activar: no se toco nada instalado.
if (Test-Path -LiteralPath "$MARCA.tmp") { Remove-Item -LiteralPath "$MARCA.tmp" -Force }

# --- 2. La copia ------------------------------------------------------------------------------
if ($Commit -cnotmatch '^[0-9a-f]{40}$') { throw 'Pasa el SHA COMPLETO del commit (40 caracteres, en minusculas).' }
$aqui = $PSScriptRoot
$repo = (Resolve-Path -LiteralPath (Join-Path $aqui '..\..')).Path
if ((Split-Path -Parent $repo) -ne $env:ProgramFiles -or (Split-Path -Leaf $repo) -notlike 'flujo-instalador-*') {
    throw "Corre el instalador desde la copia del README (C:\Program Files\flujo-instalador-...), no desde $repo."
}
# Inspeccion de entrada: la copia tiene que llegar ya protegida (el bloque del README lo hace en A4).
Test-Protegido $repo
# Primero las operaciones de Git (algunas escriben en .git: indice, origin/main); despues se vuelve a
# proteger el arbol completo y se inspecciona.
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
Set-Seguro $repo
Test-Protegido $repo
Write-Host "Cuenta instalador, copia protegida y limpia en $Commit, que ya esta en main de GitHub."
if ($SoloVerificar) { Write-Host 'Verificacion previa correcta.'; return }

# --- 3. Usuario agentes -----------------------------------------------------------------------
if ($SidAgentes -notmatch $PATRON_SID) { throw 'Falta -SidAgentes (el SID del usuario agentes).' }
$ag = Get-LocalUser -Name 'agentes' -ErrorAction SilentlyContinue
if (-not $ag) { throw "No existe el usuario 'agentes'." }
if ($ag.SID.Value -ne $SidAgentes) { throw "El usuario 'agentes' tiene SID $($ag.SID.Value), no $SidAgentes." }
if (-not $ag.Enabled) { throw "El usuario 'agentes' esta deshabilitado." }
if ($SidAgentes -eq $SidExento) { throw "El usuario exento no puede ser 'agentes'." }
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
if (Test-Path 'HKLM:\SOFTWARE\Policies\ClaudeCode') { throw 'Ya hay una politica de Claude en el registro (HKLM\SOFTWARE\Policies\ClaudeCode). Se detiene sin tocarla.' }
$hayAnterior = Test-Path -LiteralPath $DESTINO
$hashesAnteriores = $null
if ($hayAnterior) {
    Test-Protegido $DESTINO
    if (-not (Test-Manifiesto $DESTINO)) {
        throw "En $DESTINO hay una configuracion que no es una instalacion reconocible de este kit (o esta desactivada). Se detiene sin tocarla."
    }
    $hashesAnteriores = Get-Hashes $DESTINO
    Write-Host 'Hay una instalacion anterior de este kit, reconocida por su manifiesto.'
}

# --- 6. Preparar ------------------------------------------------------------------------------
$prep = Join-Path $env:ProgramFiles ('ClaudeCode.prep-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $prep | Out-Null
Set-Seguro $prep
Test-Protegido $prep
Test-Herencia $prep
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
if (-not (Test-Manifiesto $prep)) { throw 'La carpeta preparada no coincide con su manifiesto (o exentos.txt no es exactamente tu SID).' }

# --- 7. Probar lo preparado (todo dentro de la carpeta protegida) ------------------------------
# La cuenta instalador NO esta exenta: la guardia preparada tiene que bloquearla como a 'agentes'.
Invoke-Pruebas (Join-Path $prep 'guardias\modo.exe')
# Camino exento: una copia aparte cuyo exentos.txt exime a la cuenta instalador.
$pe = Join-Path $prep 'prueba-exento'
New-Item -ItemType Directory -Path $pe | Out-Null
Copy-Item -LiteralPath (Join-Path $prep 'guardias\modo.exe') -Destination $pe
Set-Content -LiteralPath (Join-Path $pe 'exentos.txt') -Value $yo.User.Value -Encoding ASCII
Set-Seguro $prep
Test-Protegido $prep
Invoke-Pruebas (Join-Path $pe 'modo.exe') -Exento
Remove-Item -LiteralPath $pe -Recurse -Force
if (-not (Test-Manifiesto $prep)) { throw 'La carpeta preparada no coincide con su manifiesto.' }

# --- 8. Respaldo, marca y activacion ----------------------------------------------------------
if ($hayAnterior) {
    $respaldo = "$DESTINO.respaldo-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    try {
        Copy-Item -LiteralPath $DESTINO -Destination $respaldo -Recurse
        Set-Seguro $respaldo
        Test-Protegido $respaldo
        if (-not (Test-MismosHashes $respaldo $hashesAnteriores) -or -not (Test-Manifiesto $respaldo)) { throw 'El respaldo no coincide con la instalacion anterior.' }
    } catch {
        if (Test-Path -LiteralPath $respaldo) { Remove-Item -LiteralPath $respaldo -Recurse -Force -ErrorAction SilentlyContinue }
        throw "No se pudo hacer un respaldo verificado; no se cambio nada. Motivo: $($_.Exception.Message)"
    }
    Write-Host "Respaldo verificado en $respaldo"
}
# La marca se pone DESPUES del respaldo verificado y dice cual es, para recuperarse tras un reinicio.
# Se escribe completa en un temporal y se renombra: nunca queda una marca a medio escribir.
$marcaTmp = "$MARCA.tmp"
Set-Content -LiteralPath $marcaTmp -Value ("commit=$Commit`r`nrespaldo=" + $(if ($respaldo) { $respaldo } else { '(primera instalacion, sin respaldo)' }) + "`r`ninicio=$((Get-Date).ToString('s'))") -Encoding ASCII
Move-Item -LiteralPath $marcaTmp -Destination $MARCA
try {
    Invoke-Activacion $prep $hayAnterior
    if (-not $hayAnterior) { $prep = $null }
    # --- 9. Verificar lo instalado --------------------------------------------------------------
    Set-Seguro $DESTINO
    Test-Protegido $DESTINO
    if (-not (Test-Manifiesto $DESTINO)) { throw 'Lo instalado no coincide con su manifiesto.' }
    $m = Get-Content -LiteralPath (Join-Path $DESTINO 'guardias\instalacion.json') -Raw | ConvertFrom-Json
    if (-not ($m.commit -is [string]) -or $m.commit -cne $Commit -or -not ($m.exento -is [string]) -or $m.exento -cne $SidExento) { throw 'El manifiesto instalado no es de este commit o de tu usuario.' }
    Invoke-Pruebas $RUTA_GUARDIA   # instalador no esta exenta: la guardia instalada tiene que bloquearla
} catch {
    $motivo = $_.Exception.Message
    try { Restore-Anterior } catch {
        throw ("Fallo la activacion (motivo: $motivo) Y TAMBIEN la restauracion (motivo: $($_.Exception.Message)). " +
               "La marca $MARCA queda puesta; respaldo: $(if ($respaldo) { $respaldo } else { 'ninguno (primera instalacion)' }). Sigue el README, 'Si una instalacion quedo a medias'.")
    }
    throw "Fallo la activacion; se restauro lo anterior. Motivo: $motivo"
}
Remove-Item -LiteralPath $MARCA -Force

Get-ChildItem -LiteralPath $DESTINO -Recurse -File | ForEach-Object { Write-Host ('OK  {0}  {1}' -f $_.FullName, (Get-Hash $_.FullName).Substring(0, 16)) }
Write-Host ''
Write-Host 'Listo. Cierra esta ventana, cierra sesion en instalador, entra con tu usuario y abre una sesion nueva de Claude.'
if ($respaldo) { Write-Host "Respaldo de la version anterior: $respaldo" }

} finally {
    if ($prep -and (Test-Path -LiteralPath $prep)) { Remove-Item -LiteralPath $prep -Recurse -Force -ErrorAction SilentlyContinue }
    if ($tengoMutex) { $mutex.ReleaseMutex() }
    if ($mutex) { $mutex.Dispose() }
}
