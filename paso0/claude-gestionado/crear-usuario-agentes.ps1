# Crea (o verifica) el usuario de Windows donde viven Orca y los agentes del kit (D14).
# Correr en Windows PowerShell 5.1 de 64 bits, COMO ADMINISTRADOR:
#   powershell -ExecutionPolicy Bypass -File .\crear-usuario-agentes.ps1
#
# - Si el usuario no existe: lo crea ESTANDAR (solo en "Usuarios"), con la contrasena que escribas.
# - Si ya existe: NO lo modifica. Solo verifica que sea seguro y, si no lo es, se detiene.
# - En los dos casos verifica al final: habilitado, miembro de Usuarios, NO miembro de
#   Administradores ni de docker-users, y muestra su SID.
# Los grupos se identifican por SID (no por nombre), asi funciona en Windows en espanol o ingles.
# docker-users NO se agrega aqui: quien usa el motor de Docker se decide al disenar el ejecutor.
$ErrorActionPreference = 'Stop'
$nombre = 'agentes'
$SID_USUARIOS = 'S-1-5-32-545'
$SID_ADMINS   = 'S-1-5-32-544'

$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Abre PowerShell como administrador y vuelve a correr este script.'
}
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }
Import-Module Microsoft.PowerShell.LocalAccounts

function Get-GrupoPorSid([string]$sid) {
    Get-LocalGroup | Where-Object { $_.SID.Value -eq $sid }
}
function Test-Miembro($grupo, [string]$sidUsuario) {
    if (-not $grupo) { return $false }
    @(Get-LocalGroupMember -Group $grupo | Where-Object { $_.SID.Value -eq $sidUsuario }).Count -gt 0
}

$usuarios = Get-GrupoPorSid $SID_USUARIOS
$admins   = Get-GrupoPorSid $SID_ADMINS
if (-not $usuarios -or -not $admins) { throw 'No se encontraron los grupos Usuarios/Administradores por SID.' }

$u = Get-LocalUser -Name $nombre -ErrorAction SilentlyContinue
if ($u) {
    Write-Host "El usuario '$nombre' ya existe (SID $($u.SID.Value)). No se modifica: solo se verifica."
} else {
    $clave = Read-Host -AsSecureString "Contrasena para el usuario '$nombre'"
    $u = New-LocalUser -Name $nombre -Password $clave -FullName 'Agentes (Orca)' `
        -Description 'Orca y agentes de IA del kit flujo (usuario estandar)' -PasswordNeverExpires
    Add-LocalGroupMember -Group $usuarios -Member $u
    Write-Host "Usuario '$nombre' creado (SID $($u.SID.Value))."
}

# Verificacion (igual en la primera y en cualquier ejecucion posterior)
$u = Get-LocalUser -Name $nombre
$sid = $u.SID.Value
$problemas = @()
if (-not $u.Enabled)                    { $problemas += 'esta deshabilitado' }
if (-not (Test-Miembro $usuarios $sid)) { $problemas += "no es miembro de '$($usuarios.Name)'" }
if (Test-Miembro $admins $sid)          { $problemas += "ES MIEMBRO DE '$($admins.Name)' (debe ser estandar)" }
$docker = Get-LocalGroup -Name 'docker-users' -ErrorAction SilentlyContinue
if (Test-Miembro $docker $sid)          { $problemas += "es miembro de 'docker-users' (no debe, por ahora)" }

$grupos = Get-LocalGroup | Where-Object { Test-Miembro $_ $sid } | ForEach-Object { $_.Name }
Write-Host "Usuario: $($u.Name) | SID: $sid | Habilitado: $($u.Enabled) | Grupos: $($grupos -join ', ')"
if ($problemas.Count -gt 0) {
    throw ("El usuario '$nombre' NO es seguro para los agentes: " + ($problemas -join '; ') +
           ". Revisalo a mano antes de seguir; este script no lo cambia.")
}
Write-Host "OK: '$nombre' es un usuario estandar, habilitado, sin administrador ni docker-users."
