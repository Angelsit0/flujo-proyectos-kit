# Crea el usuario de Windows donde viven Orca y los agentes (paso 0).
# Correr en PowerShell COMO ADMINISTRADOR:
#   powershell -ExecutionPolicy Bypass -File .\crear-usuario-agentes.ps1
# Es un usuario ESTANDAR (sin permisos de administrador). Te pide la contrasena.
# Se agrega a docker-users para que el ejecutor del kit (flujo probar / verificar) use Docker.
$ErrorActionPreference = 'Stop'
$nombre = 'agentes'
if (Get-LocalUser -Name $nombre -ErrorAction SilentlyContinue) {
    Write-Host "El usuario '$nombre' ya existe."
} else {
    $clave = Read-Host -AsSecureString "Contrasena para el usuario '$nombre'"
    New-LocalUser -Name $nombre -Password $clave -FullName 'Agentes (Orca)' -Description 'Orca y agentes de IA del kit flujo' -PasswordNeverExpires | Out-Null
    Add-LocalGroupMember -Group 'Usuarios' -Member $nombre -ErrorAction SilentlyContinue
    Add-LocalGroupMember -Group 'Users' -Member $nombre -ErrorAction SilentlyContinue
}
if (Get-LocalGroup -Name 'docker-users' -ErrorAction SilentlyContinue) {
    Add-LocalGroupMember -Group 'docker-users' -Member $nombre -ErrorAction SilentlyContinue
}
$u = Get-LocalUser -Name $nombre
Write-Host "Usuario: $($u.Name)  SID: $($u.SID)  Habilitado: $($u.Enabled)"
Write-Host ("Grupos: " + ((Get-LocalGroup | Where-Object { (Get-LocalGroupMember $_ -ErrorAction SilentlyContinue).Name -match "\$nombre$" }).Name -join ', '))
