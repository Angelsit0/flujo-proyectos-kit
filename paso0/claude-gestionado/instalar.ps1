# Instala la configuracion gestionada de Claude Code con la guardia "modo" (paso 0, D14).
#
# NO lo corras desde tu carpeta de trabajo: un agente puede haber cambiado esos archivos.
# Correlo desde una copia LIMPIA del commit que aprobaste en GitHub, descargada como
# administrador en una carpeta donde solo un administrador puede escribir. Los pasos
# exactos estan en el README de esta carpeta. Resumen:
#   $c = '<SHA del commit de merge del PR, copiado de GitHub>'
#   $d = "$env:ProgramFiles\flujo-instalador"
#   git clone https://github.com/Angelsit0/flujo-proyectos-kit.git $d ; git -C $d checkout $c
#   powershell -ExecutionPolicy Bypass -File "$d\paso0\claude-gestionado\instalar.ps1" -Commit $c
#
# Que hace, en orden (si algo falla antes del paso 6, no cambia nada de lo instalado):
#  1. Comprueba: administrador, 64 bits, que corre desde Program Files, que la copia esta
#     limpia, en el commit indicado, y que ese commit ya esta en main de GitHub (aprobado).
#  2. Te pide confirmar que el usuario que queda EXENTO es tu usuario personal.
#  3. Prepara todo en C:\Program Files\ClaudeCode.nuevo: compila la guardia y escribe exentos.txt.
#  4. Prueba la guardia preparada con todos los casos de pruebas\casos.json (exento y no exento).
#  5. Respalda la instalacion anterior, si existe, en ClaudeCode.respaldo-<fecha>.
#  6. Pone la guardia en su lugar y activa managed-settings.json AL FINAL.
#  7. Verifica que ni Usuarios, ni Usuarios autenticados, ni Todos, ni 'agentes' puedan escribir ahi.
param([Parameter(Mandatory = $true)][string]$Commit)
$ErrorActionPreference = 'Stop'

# --- 1. Comprobaciones previas -------------------------------------------------------------
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Abre PowerShell como administrador.'
}
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }

$aqui = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $aqui '..\..')).Path
if (-not $repo.StartsWith($env:ProgramFiles + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw "Corre el instalador desde una copia limpia dentro de $env:ProgramFiles (ver README), no desde $repo."
}
$head = (git -C $repo rev-parse HEAD).Trim()
if ($Commit.Length -lt 7 -or -not $head.StartsWith($Commit, [StringComparison]::OrdinalIgnoreCase)) {
    throw "La copia esta en $head y no en el commit indicado ($Commit)."
}
if (git -C $repo status --porcelain) { throw 'La copia tiene cambios locales: descargala de nuevo.' }
git -C $repo fetch --quiet origin main
git -C $repo merge-base --is-ancestor $head origin/main
if ($LASTEXITCODE -ne 0) { throw "El commit $head no esta en main de GitHub: aprueba y fusiona el PR primero." }
Write-Host "Copia limpia en el commit $head, que ya esta en main."

# --- 2. Usuario exento ---------------------------------------------------------------------
if ($yo.Name -match '\\agentes$') { throw 'Estas como el usuario agentes: corre esto con TU usuario personal.' }
Write-Host ''
Write-Host "Usuario que quedara EXENTO (Claude sigue igual que antes para el): $($yo.Name)  [$($yo.User.Value)]"
$r = Read-Host 'Escribe SI si es tu usuario personal'
if ($r -cne 'SI') { throw 'Cancelado: no se cambio nada.' }

# --- 3. Preparar ---------------------------------------------------------------------------
$destino = Join-Path $env:ProgramFiles 'ClaudeCode'
$nuevo   = "$destino.nuevo"
if (Test-Path -LiteralPath $nuevo) { Remove-Item -LiteralPath $nuevo -Recurse -Force }
New-Item -ItemType Directory -Path (Join-Path $nuevo 'guardias') | Out-Null
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $csc -nologo -optimize+ -r:System.Web.Extensions.dll "-out:$nuevo\guardias\modo.exe" (Join-Path $aqui 'guardias\modo.cs')
if ($LASTEXITCODE -ne 0) { throw 'No se pudo compilar la guardia. No se cambio nada.' }
Set-Content -LiteralPath (Join-Path $nuevo 'guardias\exentos.txt') -Value $yo.User.Value -Encoding ASCII

# --- 4. Probar la guardia preparada --------------------------------------------------------
$probar = Join-Path $aqui 'pruebas\probar-guardia.ps1'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $probar -Guardia "$nuevo\guardias\modo.exe" -Exento | Select-Object -Last 1
if ($LASTEXITCODE -ne 0) { throw 'La guardia preparada fallo las pruebas como usuario exento. No se cambio nada.' }
$tmp = Join-Path $env:TEMP ('modo-prueba-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
Copy-Item -LiteralPath "$nuevo\guardias\modo.exe" -Destination $tmp
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $probar -Guardia "$tmp\modo.exe" | Select-Object -Last 1
$okNoExento = ($LASTEXITCODE -eq 0)
Remove-Item -LiteralPath $tmp -Recurse -Force
if (-not $okNoExento) { throw 'La guardia preparada fallo las pruebas como usuario NO exento. No se cambio nada.' }

# --- 5. Respaldo ---------------------------------------------------------------------------
if (Test-Path -LiteralPath $destino) {
    $respaldo = "$destino.respaldo-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Move-Item -LiteralPath $destino -Destination $respaldo
    Write-Host "Instalacion anterior respaldada en $respaldo"
}

# --- 6. Activar (managed-settings.json al final) -------------------------------------------
Move-Item -LiteralPath $nuevo -Destination $destino
Copy-Item -LiteralPath (Join-Path $aqui 'managed-settings.json') -Destination $destino

# --- 7. Permisos ---------------------------------------------------------------------------
$prohibidos = @('S-1-5-32-545', 'S-1-5-11', 'S-1-1-0', 'S-1-5-4')
$ag = Get-LocalUser -Name 'agentes' -ErrorAction SilentlyContinue
if ($ag) { $prohibidos += $ag.SID.Value }
$escritura = [Security.AccessControl.FileSystemRights]'Write, Modify, FullControl, CreateFiles, AppendData, Delete, ChangePermissions, TakeOwnership'
$malos = @()
foreach ($item in @(Get-Item -LiteralPath $destino) + @(Get-ChildItem -LiteralPath $destino -Recurse)) {
    foreach ($a in (Get-Acl -LiteralPath $item.FullName).Access) {
        try { $sid = $a.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value } catch { continue }
        if ($a.AccessControlType -eq 'Allow' -and $prohibidos -contains $sid -and ($a.FileSystemRights -band $escritura)) {
            $malos += "$($item.FullName): $($a.IdentityReference) $($a.FileSystemRights)"
        }
    }
}
if ($malos.Count -gt 0) {
    Remove-Item -LiteralPath (Join-Path $destino 'managed-settings.json') -Force
    throw ("Permisos inseguros; se desactivo managed-settings.json:`n" + ($malos -join "`n"))
}

Get-ChildItem -LiteralPath $destino -Recurse -File | ForEach-Object {
    Write-Host ("OK  {0}  {1}" -f $_.FullName, (Get-FileHash -LiteralPath $_.FullName).Hash.Substring(0, 16))
}
Write-Host ''
Write-Host 'Listo. Cierra TODAS las sesiones de Claude Code (tambien las de Orca) y abre una nueva.'
Write-Host "Para desactivar: borra $destino\managed-settings.json (como administrador)."
Write-Host "Ya puedes borrar la copia de instalacion: Remove-Item -Recurse -Force '$repo'"
