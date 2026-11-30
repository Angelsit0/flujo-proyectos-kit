# Crea (o verifica) el usuario de Windows donde viven Orca y los agentes del kit (D14).
# Se corre como ADMINISTRADOR, desde la copia limpia y siguiendo el README (PowerShell sin perfil).
#
# - Si 'agentes' no existe: lo crea ESTANDAR (solo en el grupo Usuarios) con la contrasena que escribas.
# - Si ya existe: NO lo modifica y se DETIENE, salvo que confirmes que es tuyo pasando su SID:
#       -AceptarExistente S-1-5-21-...
# - Al final verifica siempre: habilitado y miembro UNICAMENTE de Usuarios (ningun otro grupo:
#   ni Administradores, ni docker-users, ni Operadores de copia de seguridad, etc.).
# - Muestra el SID: ANOTALO, instalar.ps1 lo pide (-SidAgentes).
# Los grupos se identifican por SID, asi funciona igual en Windows en espanol o en ingles.
param([string]$AceptarExistente = '')
$ErrorActionPreference = 'Stop'
# Solo modulos del sistema: un modulo plantado en Documentos no se carga como administrador.
$env:PSModulePath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\Modules'
Import-Module (Join-Path $env:PSModulePath 'Microsoft.PowerShell.LocalAccounts')

$nombre = 'agentes'
$SID_USUARIOS = 'S-1-5-32-545'

$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Abre PowerShell como administrador y vuelve a correr este script.'
}
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }
$cuentaInstalador = Get-LocalUser -Name 'instalador' -ErrorAction SilentlyContinue
if (-not $cuentaInstalador -or $yo.User.Value -ne $cuentaInstalador.SID.Value) {
    throw "Esto se corre desde la cuenta LOCAL 'instalador' (estas como $($yo.Name)). Ver README."
}

function Get-GruposDe([string]$sidUsuario) {
    Get-LocalGroup | Where-Object {
        @(Get-LocalGroupMember -Group $_ | Where-Object { $_.SID.Value -eq $sidUsuario }).Count -gt 0
    }
}

$usuarios = Get-LocalGroup | Where-Object { $_.SID.Value -eq $SID_USUARIOS }
if (-not $usuarios) { throw 'No se encontro el grupo Usuarios por su SID.' }

$u = Get-LocalUser -Name $nombre -ErrorAction SilentlyContinue
if ($u) {
    if ($AceptarExistente -ne $u.SID.Value) {
        throw ("Ya existe un usuario '$nombre' con SID $($u.SID.Value). Este script no lo toca. " +
               "Si lo creaste tu para el kit, vuelve a correrlo con: -AceptarExistente $($u.SID.Value)")
    }
    Write-Host "Usuario '$nombre' existente, aceptado por su SID. No se modifica: solo se verifica."
} else {
    if ($AceptarExistente) { throw "Pasaste -AceptarExistente pero el usuario '$nombre' no existe." }
    $clave = Read-Host -AsSecureString "Contrasena para el nuevo usuario '$nombre'"
    $u = New-LocalUser -Name $nombre -Password $clave -FullName 'Agentes (Orca)' `
        -Description 'Orca y agentes de IA del kit flujo (usuario estandar)' -PasswordNeverExpires
    Add-LocalGroupMember -Group $usuarios -Member $u
    Write-Host "Usuario '$nombre' creado."
}

# Verificacion (la misma en la primera ejecucion y en las siguientes)
$u = Get-LocalUser -Name $nombre
$sid = $u.SID.Value
$grupos = @(Get-GruposDe $sid)
$problemas = @()
if (-not $u.Enabled) { $problemas += 'esta deshabilitado' }
if (@($grupos | Where-Object { $_.SID.Value -eq $SID_USUARIOS }).Count -ne 1) { $problemas += "no es miembro de '$($usuarios.Name)'" }
$otros = @($grupos | Where-Object { $_.SID.Value -ne $SID_USUARIOS })
if ($otros.Count -gt 0) { $problemas += ('es miembro de otros grupos: ' + (($otros | ForEach-Object { "$($_.Name) ($($_.SID.Value))" }) -join ', ')) }

Write-Host ''
Write-Host "Usuario: $($u.Name) | Habilitado: $($u.Enabled) | Grupos: $(($grupos | ForEach-Object { $_.Name }) -join ', ')"
Write-Host "SID de '$nombre' (ANOTALO, lo pide instalar.ps1):  $sid"
if ($problemas.Count -gt 0) {
    throw ("El usuario '$nombre' NO es seguro para los agentes: " + ($problemas -join '; ') +
           '. Corrigelo a mano; este script no lo cambia.')
}
Write-Host "OK: '$nombre' es un usuario estandar, habilitado y solo en '$($usuarios.Name)'."
