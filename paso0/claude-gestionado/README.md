# Usuario de agentes y configuración gestionada de Claude Code (paso 0, punto 8)

**Decisión D14 (2026-11-30):** Orca, el coordinador y los agentes del kit viven en un **usuario de Windows aparte, `agentes`**, estándar y sin permisos de administrador. Tu usuario personal sigue como siempre: tus sesiones de GitHub, tus otros proyectos y Claude en el modo que quieras.

## Por qué un usuario aparte

| | Tu usuario | Usuario `agentes` |
|---|---|---|
| Sesión de GitHub | La tuya (`gh`, navegador, VS Code) | **Ninguna**. Solo la clave del bot |
| Claude Code | Sin cambios: auto, bypass, docker, todo igual | Solo los modos `default`, `acceptEdits` y `plan`. Filtro auxiliar sobre `gh pr merge`, `gh pr review`, `gh auth`, `docker`, `podman` y `wsl` |
| Tus archivos | Tuyos | No puede leer `C:\Users\Angel Gabriel`: Windows lo impide |
| Trabajo del kit | **Ninguno**. Tu usuario es solo para ti | El coordinador, los workers y los reintentos |

**Regla:** desde que existe `agentes`, **ningún agente del kit trabaja en tu usuario**. Ahí está tu sesión de GitHub, y la guardia te deja exento.

**La barrera real** contra aprobar o fusionar es que `agentes` **no tiene ninguna credencial de GitHub** que pueda hacerlo. La del bot ya la bloquean los rulesets. La guardia es una capa más.

## Las tres cuentas

| Cuenta | Tipo | Para qué |
|---|---|---|
| Tu usuario (`Angel Gabriel`) | Administrador | Tu día a día. **Ningún** agente del kit trabaja aquí |
| `agentes` | **Estándar** | Orca y todos los agentes del kit |
| `instalador` | Administrador, **limpia** | **Solo** instalar, actualizar, desactivar o restaurar la configuración gestionada. Nunca corre un agente ni se usa para otra cosa |

## Archivos

| Archivo | Qué hace |
|---|---|
| `managed-settings.json` | Se instala en `C:\Program Files\ClaudeCode\`. Solo pone la guardia `modo` antes de **cada** herramienta, con `onFailure: block` |
| `guardias/modo.cs` | Fuente de la guardia. El instalador la compila a `modo.exe` con el compilador de C# que trae Windows. Exime por SID, tomado del token de Windows, al usuario de `exentos.txt`: **tu** usuario, que confirmas al instalar. A cualquier otro usuario solo le acepta los modos `default`, `acceptEdits` y `plan`, y le aplica el filtro de comandos. Si no puede leer la entrada, niega |
| `pruebas/casos.json` y `pruebas/probar-guardia.ps1` | Los 27 casos de la guardia. El instalador los corre sobre la guardia preparada como **no exento** (la cuenta `instalador` no está exenta) y, con una copia aparte que exime a `instalador`, el camino exento |
| `pruebas/probar-con-claude.py` | La prueba con Claude Code real (ver "Probado") |
| `pruebas/probar-actualizacion.ps1` | La prueba, sin administrador, de la actualización y la restauración (ver "Probado") |
| `pruebas/verificar-bot.py` | Comprueba, desde `agentes`, que la clave traspasada es la del bot y que el bot solo tiene sus permisos y sus dos repos |
| `crear-usuario-agentes.ps1` | Crea `agentes` como usuario **estándar** (solo en el grupo Usuarios) y muestra su SID. Si `agentes` ya existe, **no lo toca y se detiene**, salvo que confirmes su SID con `-AceptarExistente`. Siempre verifica que esté habilitado y que esté **solo** en Usuarios. Los grupos se buscan por SID |
| `instalar.ps1` | Solo corre en la cuenta `instalador`. Con `-SoloVerificar`, comprueba la cuenta, la carpeta y la copia. Sin él, instala: prepara y prueba la guardia, respalda, activa con reemplazo atómico, verifica y, si algo falla, restaura. Reconoce sus instalaciones anteriores por un manifiesto con hashes y exige que solo Administradores, SYSTEM y TrustedInstaller sean dueños o puedan escribir |

**Por qué no hay claves fijas** (`disableBypassPermissionsMode`, `disableAutoMode`, `deny`): el archivo gestionado vale para **todos** los usuarios de la PC, así que también afectarían al tuyo. La versión por usuario (registro `HKCU`) la puede modificar el propio usuario, así que no sirve como barrera ([documentación](https://code.claude.com/docs/en/managed-settings)).

## Probado

- **Guardia:** 27 de 27 casos, como usuario no exento y como exento. Entre ellos: los modos prohibidos, el JSON roto, el campo ausente, los comandos encadenados, `docker.exe` con ruta completa, `/usr/bin/docker` y `gh.exe` entre comillas.
- **Con Claude Code 2.1.332 real** (`pruebas/probar-con-claude.py`): 13 de 13. El hook va en la configuración de un proyecto temporal, así que no toca la PC. El probador:
  - lee los eventos reales de Claude (`stream-json`), no lo que responde el modelo;
  - exige que el último evento sea un `result` de éxito;
  - solo cuenta el intento de la **operación exacta del caso** (la ruta de ese archivo o ese comando completo), con un ID válido;
  - exige que el error **empiece** con `PreToolUse:<herramienta> hook error`;
  - en los bloqueos de la guardia exige **el motivo de ese caso** (por ejemplo, `'auto' no esta permitido`);
  - rechaza cualquier intento posterior de la misma operación que haya funcionado;
  - guarda los eventos completos de cada caso como evidencia.

  | Caso | Resultado |
  |---|---|
  | Usuario no exento, modos `default`, `acceptEdits` y `plan` | Pasa |
  | Usuario no exento, modos `auto` y bypass; `docker --version` permitido en `allowedTools` | **Bloquea** (`guardia`) |
  | Exe inexistente (`hook-falla`); hook que se pasa del `timeout` (`hook-timeout`) | **Bloquea** (`onFailure: block` funciona) |
  | **Usuario exento** (el dueño), en bypass y con `docker` | Pasa: todo sigue igual que antes |
  | Sin hook (control) | Pasa: lo bloqueado arriba lo bloquea la guardia |

  **Hallazgo:** el hook tiene que llevar `command` **más `args`**. Sin `args`, Claude Code pasa el comando por una shell, la ruta con espacios (`Program Files`) se rompe y el hook falla. Como falla cerrado, eso bloquearía todo. `--guardia-modo` no lo usa la guardia: está para que Claude ejecute el programa directamente.
- **Actualización y restauración en Windows PowerShell 5.1** (`pruebas/probar-actualizacion.ps1`, sin administrador, sobre instalaciones simuladas). Usa las funciones **reales** del instalador (`Invoke-Activacion` y `Restore-Anterior`). 0 fallos en 8 escenarios:
  - una actualización normal;
  - un fallo inducido en cada uno de los 4 archivos: quedan **exactamente** los archivos anteriores, comprobados por hash, y se retira la marca;
  - un bloqueo que **persiste** durante la restauración: falla, lo avisa y **deja la marca puesta**;
  - una primera instalación normal, y otra cuya verificación falla: se retira por completo. **Hallazgo:** en PowerShell 5.1, `[IO.File]::Replace(..., $null)` falla, porque `$null` llega como `""`. Por eso el instalador usa `NullString`.
- **Los bloques del README, ejecutados de verdad** (`pruebas/probar-bloques-readme.py`): 17 de 17, más la limpieza comprobada. Corre los bloques **literales** sin administrador y **sin la clave real**: sustituye solo la identidad, `icacls`, las rutas de `Program Files` y la clave, que es ficticia. El verificador sí se descarga de GitHub, pero lo ejecuta un sustituto local. Cubre la instalación (A1–A4 y el rechazo de un commit fuera de `main`), la recuperación (los dos casos y siete marcas o respaldos inválidos, incluidos un `commit` y un hash puestos como `true`), el paso 8c.2 y el 8c.4 (perfil limpio; rechazo del verificador **después** de copiar, donde la copia propia se vacía por el mismo archivo abierto y queda vacía, sin borrar nada por ruta; huella equivocada; carpeta que otros pueden leer; y un `flujo-bot.pem` ajeno que ya existía y queda intacto). **Hallazgos:** en PowerShell 5.1, `h` es un alias de `Get-History` y los alias le ganan a las funciones, así que todas las funciones de los bloques se llaman `Flujo-…`. Con `-ne`, PowerShell convierte el lado derecho al tipo del izquierdo: un `true` en el manifiesto "igualaba" cualquier hash. Ahora todo campo tiene que ser texto y se compara de forma exacta. Además, los perfiles y `%TEMP%` traen una ACE de OWNER RIGHTS (`S-1-3-4`), que se admite en los permisos pero no como dueño.
- **Permisos por lista cerrada:** una concesión de escritura a un SID cualquiera, o un dueño que no sea Administradores, SYSTEM o TrustedInstaller, se detecta. Administradores con control total y Usuarios con lectura y ejecución, no.

## Instalar

**Por qué desde otra cuenta.** Todo lo que se ejecuta como administrador **dentro de tu usuario** hereda tu entorno: variables (algunas, como `COR_PROFILER`, pueden inyectar código en cualquier programa .NET, también en PowerShell), configuración de Git, certificados y perfil. Un agente que trabajó en tu usuario pudo dejar algo ahí, y ninguna comprobación posterior lo detectaría. Por eso **todo** lo administrativo de este paso se hace desde una **cuenta de administrador limpia, `instalador`**, en la que nunca corrió un agente: instalar, actualizar, desactivar y restaurar.

### 1. Crear la cuenta `instalador` (una sola vez, sin consola)

Se hace con la interfaz de Windows, para no ejecutar nada como administrador desde tu usuario:

1. **Configuración → Cuentas → Otros usuarios → Agregar cuenta**.
2. **"No tengo los datos de inicio de sesión de esta persona" → "Agregar un usuario sin cuenta Microsoft"**.
3. Nombre: `instalador`. Ponle una contraseña **larga y única**, y guárdala.
4. De vuelta en **Otros usuarios**, entra en `instalador` → **Cambiar el tipo de cuenta → Administrador**.

La cuenta **queda habilitada**: desactivarla obligaría a reactivarla desde una consola de administrador de tu usuario, que es justo lo que se quiere evitar. No la uses para nada más.

### 2. Preparar el momento

1. Ten a mano el **SHA completo del commit de merge** del PR fusionado (40 caracteres). En GitHub, entra al PR → "merged commit `abc1234`" → copia el SHA completo de la página del commit. Puedes anotarlo desde el celular.
2. Cierra **todas** las sesiones de Claude, Codex y Orca de tu usuario y **cierra sesión** en Windows (no basta con cambiar de usuario).
3. Inicia sesión como **`instalador`**.

### 3. Instalar (desde `instalador`)

1. **Copia el bloque desde GitHub, no desde una copia local.** En el navegador de `instalador` (no hace falta iniciar sesión en GitHub), abre este README **en el commit aprobado**:
   `https://github.com/Angelsit0/flujo-proyectos-kit/blob/<SHA>/paso0/claude-gestionado/README.md`
2. Abre **Inicio → escribe `PowerShell` → clic derecho en "Windows PowerShell" → Ejecutar como administrador**.
3. Pega **todo** el bloque de una vez, después de cambiar las líneas de arriba (el SHA y tu usuario de Windows). El bloque se detiene en el primer error.

```powershell
& {
$c = 'PEGA_AQUI_EL_SHA_COMPLETO'          # SHA de 40 caracteres del commit de merge
$tuUsuario = 'Angel Gabriel'              # tu usuario personal de Windows (el que queda exento)
$aceptarAgentes = ''                      # solo si 'agentes' ya existia y lo reconoces: su SID
$ErrorActionPreference = 'Stop'
$env:PSModulePath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\Modules"
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
$inst = Get-LocalUser -Name 'instalador' -ErrorAction SilentlyContinue
if (-not $inst -or $yo.User.Value -ne $inst.SID.Value) { throw "Esto se corre en la cuenta LOCAL 'instalador' (estas como $($yo.Name))." }
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abre PowerShell como administrador.' }
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }
if ($c -cnotmatch '^[0-9a-f]{40}$') { throw 'Pega el SHA COMPLETO (40 caracteres, en minusculas).' }
# Lista cerrada: solo Administradores, SYSTEM y TrustedInstaller pueden ser duenos o escribir.
$duenos = @('S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464')   # los unicos duenos admitidos
$ok = $duenos + 'S-1-3-4'   # quien puede tener permisos de escritura: los mismos mas OWNER RIGHTS (= el dueno, ya comprobado)
$w = 0x2 -bor 0x4 -bor 0x10 -bor 0x40 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000
function Flujo-Item([string]$r) {
  $i = Get-Item -LiteralPath $r -Force
  if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { return "$r es un enlace" }
  $o = $i.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value
  if ($duenos -notcontains $o) { "$r : dueno $o" }
  foreach ($a in $i.GetAccessControl('Access').GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
    if ($a.AccessControlType -eq 'Allow' -and -not ($a.PropagationFlags -band 2) -and $ok -notcontains $a.IdentityReference.Value -and ([int]$a.FileSystemRights -band $w)) { "$r : $($a.IdentityReference.Value) escribe" }
  }
}
function Flujo-Arbol([string]$r) { $m = @(@(Get-Item -LiteralPath $r -Force) + @(Get-ChildItem -LiteralPath $r -Recurse -Force) | ForEach-Object { Flujo-Item $_.FullName }); if ($m) { throw ("No es seguro:`n" + ($m -join "`n")) } }
# Flujo-Herencia: lo que HEREDARA lo que se cree adentro (ACE heredables). CREATOR OWNER pasa al dueno, que sera Administradores.
function Flujo-Herencia([string]$r) {
  foreach ($a in (Get-Item -LiteralPath $r -Force).GetAccessControl('Access').GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
    if ($a.AccessControlType -eq 'Allow' -and [int]$a.InheritanceFlags -ne 0 -and @($ok + 'S-1-3-0') -notcontains $a.IdentityReference.Value -and ([int]$a.FileSystemRights -band $w)) { "$r : $($a.IdentityReference.Value) podria escribir en lo que se cree adentro" }
  }
}
$git = "$env:ProgramFiles\Git\cmd\git.exe"; $env:GIT_CONFIG_NOSYSTEM = '1'; $env:GIT_CONFIG_GLOBAL = 'NUL'
$ic = "$env:SystemRoot\System32\icacls.exe"; $ps = "$PSHOME\powershell.exe"
function Flujo-Proteger([string]$r, [switch]$Todo) { $t = @(); if ($Todo) { $t = @('/T') }; & $ic $r /setowner '*S-1-5-32-544' @t /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /setowner fallo.' }; & $ic $r /reset @t /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /reset fallo.' } }
$pm = @(Flujo-Item $env:ProgramFiles) + @(Flujo-Herencia $env:ProgramFiles); if ($pm) { throw ('C:\Program Files no es seguro: ' + ($pm -join '; ')) }
$d = "$env:ProgramFiles\flujo-instalador-" + $c.Substring(0, 12)
if (Test-Path -LiteralPath $d) { throw "Ya existe $d. Revisalo y borralo a mano antes de seguir." }
# A1. Carpeta nueva y vacia: se protege y se inspecciona ANTES de poner nada adentro.
New-Item -ItemType Directory -Path $d | Out-Null
Flujo-Proteger $d
Flujo-Arbol $d
$hm = @(Flujo-Herencia $d); if ($hm) { throw ('La carpeta nueva heredaria permisos inseguros: ' + ($hm -join '; ')) }
function Flujo-Git { $o = & $git -c "safe.directory=$d" -C $d @args; if ($LASTEXITCODE) { throw "git $($args -join ' ') fallo." }; $o }
# A2. Descargar y comprobar origen y que el commit este en main (antes del checkout).
& $git clone --quiet --no-checkout https://github.com/Angelsit0/flujo-proyectos-kit.git $d; if ($LASTEXITCODE) { throw 'git clone fallo.' }
if ((Flujo-Git remote get-url origin).Trim() -ne 'https://github.com/Angelsit0/flujo-proyectos-kit.git') { throw 'Origen inesperado.' }
& $git -c "safe.directory=$d" -C $d merge-base --is-ancestor $c refs/remotes/origin/main
if ($LASTEXITCODE -eq 1) { throw "El commit $c no esta en main: aprueba y fusiona el PR primero." }; if ($LASTEXITCODE) { throw 'git merge-base fallo.' }
# A3. Checkout y verificacion del contenido contra el commit.
$null = Flujo-Git checkout --quiet $c
if ((Flujo-Git rev-parse HEAD).Trim() -ne $c) { throw 'HEAD no es el commit pedido.' }
$null = Flujo-Git fsck --full --strict --no-dangling
$null = Flujo-Git update-index -q --really-refresh
& $git -c "safe.directory=$d" -C $d diff-index --quiet $c --; if ($LASTEXITCODE) { throw 'La copia NO coincide con el commit.' }
if (Flujo-Git status --porcelain --ignored) { throw 'La copia tiene archivos de mas.' }
# A4. Proteger el arbol completo e inspeccionarlo ANTES de ejecutar cualquier archivo de la copia.
$enl = @(Get-ChildItem -LiteralPath $d -Recurse -Force -Attributes ReparsePoint); if ($enl) { throw ('La copia tiene enlaces: ' + ($enl.FullName -join ', ')) }
Flujo-Proteger $d -Todo
Flujo-Arbol $d
"Copia verificada y protegida en $c"
$s = "$d\paso0\claude-gestionado"
# Verificacion previa con el instalador ya verificado. Actualiza metadatos de Git del clon y lo vuelve a proteger; no crea cuentas ni politicas.
& $ps -NoProfile -ExecutionPolicy Bypass -File "$s\instalar.ps1" -Commit $c -UsuarioExento $tuUsuario -SoloVerificar
if ($LASTEXITCODE) { throw 'La verificacion previa fallo.' }
# B. Crear o verificar el usuario 'agentes' (te pide su contrasena si es nuevo)
$argsB = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$s\crear-usuario-agentes.ps1")
if ($aceptarAgentes) { $argsB += @('-AceptarExistente', $aceptarAgentes) }
& $ps @argsB; if ($LASTEXITCODE) { throw 'crear-usuario-agentes fallo.' }
$sidAgentes = (Get-LocalUser -Name 'agentes').SID.Value
# C. Instalar la guardia (te pide escribir SI para confirmar tu usuario)
& $ps -NoProfile -ExecutionPolicy Bypass -File "$s\instalar.ps1" -Commit $c -UsuarioExento $tuUsuario -SidAgentes $sidAgentes
if ($LASTEXITCODE) { throw 'instalar fallo.' }
Remove-Item -LiteralPath $d -Recurse -Force
"TODO LISTO. Copia de instalacion borrada. Cierra esta ventana."
}
```

`instalar.ps1` hace esto, en orden:
1. Solo corre en la cuenta **local** `instalador` (comprobada por SID), como administrador. Comprueba `C:\Program Files` y se detiene si una instalación anterior quedó a medias (marca `C:\Program Files\ClaudeCode.instalando`).
2. Vuelve a verificar la copia: limpia, en el commit exacto y con ese commit en `main`. Al final la vuelve a proteger y la inspecciona. Verifica que `agentes` sea estándar.
3. Te pide escribir **SI** para confirmar que el usuario exento es el tuyo.
4. Se detiene ante cualquier política de Claude que **no** sea una instalación de este kit, reconocida por su manifiesto y sus hashes.
5. Prepara la guardia en una carpeta protegida y comprueba que `exentos.txt` tenga exactamente tu SID. Le corre los 27 casos como no exento, y el camino exento con una copia aparte.
6. Respalda lo anterior y compara el respaldo con sus hashes. Recién entonces pone la marca de instalación en curso, que anota qué respaldo usó.
7. Activa la configuración. La primera vez, renombra la carpeta preparada. En una actualización, reemplaza cada archivo de forma atómica, con el JSON al final: nunca queda sin configuración.
8. Verifica el manifiesto, que **solo** Administradores, SYSTEM y TrustedInstaller sean dueños o puedan escribir, y prueba la guardia instalada. Si todo cuadra, quita la marca.

Si algo falla antes de activar, **no cambia nada**. Si falla al activar o al verificar, **restaura lo anterior y lo compara con sus hashes**. Si ni la restauración cuadra, deja la marca puesta para que lo revises.

### 4. Después

1. **Cierra la ventana de PowerShell**: el bloque deja variables de entorno cambiadas en esa consola.
2. Cierra sesión y entra con **tu** usuario. Abre una sesión nueva de Claude y comprueba que funciona igual que antes.
3. Sigue con "Preparar `agentes`", más abajo.

**Para una actualización futura:** cierra sesión en tu usuario, entra como `instalador` y repite el paso 3 con el SHA nuevo. El instalador reconoce su instalación anterior por el manifiesto y la reemplaza con respaldo.

## Si algo sale mal

Todo esto se hace **desde `instalador`**, en PowerShell como administrador. Nunca desde una consola de administrador de tu usuario.

- **Desactivar la guardia:** `Rename-Item 'C:\Program Files\ClaudeCode\managed-settings.json' managed-settings.json.desactivado`. Desactiva la guardia al instante, sin Claude ni scripts.
- **Reactivarla:** `Rename-Item 'C:\Program Files\ClaudeCode\managed-settings.json.desactivado' managed-settings.json`. Mientras esté desactivada, el instalador no la reconoce y se detiene: reactívala antes de actualizar.
- **La guardia falla cerrada:** si Claude Code no logra ejecutarla, bloquea las herramientas de **todos** los usuarios, también las tuyas. Por eso se prueba con Claude Code real antes de instalarla, y por eso desactivarla es solo renombrar el JSON.

### Si una instalación quedó a medias

Por ejemplo, si se apagó la PC durante la instalación. El siguiente intento se detiene porque existe la marca `C:\Program Files\ClaudeCode.instalando`. Ábrela con el Bloc de notas: dice el commit y **qué respaldo usó** (ese respaldo ya estaba verificado antes de tocar nada). Si ves `C:\Program Files\ClaudeCode.instalando.tmp` sin la marca, la instalación se cortó **antes** de activar: no se tocó nada instalado y el instalador la borra solo.

Pega este bloque en PowerShell como administrador, desde `instalador`. Toma el mismo bloqueo que el instalador, lee la marca, revisa el destino **antes** de tocarlo, restaura según el caso y **solo quita la marca si todo se verifica**: archivos, manifiesto, inventario y permisos. Si algo no cuadra, se detiene y deja la marca.

```powershell
& {
$ErrorActionPreference = 'Stop'
$env:PSModulePath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\Modules"
$d = 'C:\Program Files\ClaudeCode'; $marca = 'C:\Program Files\ClaudeCode.instalando'
$ic = "$env:SystemRoot\System32\icacls.exe"
$archivos = 'guardias\modo.exe', 'guardias\exentos.txt', 'guardias\instalacion.json', 'managed-settings.json'
$duenos = @('S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464')   # los unicos duenos admitidos
$ok = $duenos + 'S-1-3-4'   # quien puede tener permisos de escritura: los mismos mas OWNER RIGHTS (= el dueno, ya comprobado)
$w = 0x2 -bor 0x4 -bor 0x10 -bor 0x40 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000
function Flujo-SinEnlaces([string]$raiz) {
  foreach ($i in @(Get-Item -LiteralPath $raiz -Force) + @(Get-ChildItem -LiteralPath $raiz -Recurse -Force)) { if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "$($i.FullName) es un enlace: revisa a mano." } }
}
function Flujo-Relativos([string]$raiz) { $b = Split-Path -Parent (Get-ChildItem -LiteralPath $raiz -Force | Select-Object -First 1).FullName; @(Get-ChildItem -LiteralPath $raiz -Recurse -Force | ForEach-Object { $_.FullName.Substring($b.Length + 1) }) }
function Flujo-Valida([string]$raiz) {
  # Inventario exacto (archivos y carpetas, incluidos ocultos), manifiesto completo con sus hashes y un solo SID exento; sin enlaces; duenos y escritores de la lista cerrada.
  if ((@(Flujo-Relativos $raiz | Sort-Object) -join '|') -ne (@(@($archivos) + 'guardias' | Sort-Object) -join '|')) { return "inventario de $raiz distinto del esperado" }
  $m = Get-Content -LiteralPath (Join-Path $raiz 'guardias\instalacion.json') -Raw | ConvertFrom-Json
  foreach ($campo in 'kit', 'commit', 'exento') { if (-not ($m.$campo -is [string])) { return "manifiesto de $raiz no valido (campo $campo no es texto)" } }
  if ($m.kit -cne 'flujo-proyectos-kit' -or $m.commit -cnotmatch '^[0-9a-f]{40}$' -or $m.exento -notmatch '^S-1-5-21-\d+-\d+-\d+-\d+$') { return "manifiesto de $raiz no valido" }
  foreach ($a in 'guardias\modo.exe', 'guardias\exentos.txt', 'managed-settings.json') { $dec = $m.sha256.$a; if (-not ($dec -is [string]) -or $dec -cne (Get-FileHash -LiteralPath (Join-Path $raiz $a)).Hash) { return "$a de $raiz no coincide con su manifiesto" } }
  $l = @(Get-Content -LiteralPath (Join-Path $raiz 'guardias\exentos.txt') | Where-Object { $_.Trim() }); if ($l.Count -ne 1 -or $l[0].Trim() -cne $m.exento) { return "exentos.txt de $raiz no es el del manifiesto" }
  foreach ($i in @(Get-Item -LiteralPath $raiz -Force) + @(Get-ChildItem -LiteralPath $raiz -Recurse -Force)) {
    if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { return "$($i.FullName) es un enlace" }
    if ($duenos -notcontains $i.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value) { return "$($i.FullName) tiene un dueno no confiable" }
    foreach ($a in $i.GetAccessControl('Access').GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) { if ($a.AccessControlType -eq 'Allow' -and -not ($a.PropagationFlags -band 2) -and $ok -notcontains $a.IdentityReference.Value -and ([int]$a.FileSystemRights -band $w)) { return "$($i.FullName): $($a.IdentityReference.Value) puede escribir" } }
  }
  return ''
}
function Flujo-Proteger([string]$r) { & $ic $r /setowner '*S-1-5-32-544' /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /setowner fallo' }; & $ic $r /reset /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /reset fallo' } }
$mutex = New-Object System.Threading.Mutex($false, 'Global\flujo-instalar-claude-gestionado'); $tengo = $false
try {
  try { $tengo = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $tengo = $true }
  if (-not $tengo) { throw 'Hay una instalacion en curso: espera a que termine.' }
  if (-not (Test-Path -LiteralPath $marca)) { throw 'No hay marca: no hay nada a medias.' }
  $linea = @(Get-Content -LiteralPath $marca | Where-Object { $_ -like 'respaldo=*' })
  if ($linea.Count -ne 1) { throw 'La marca no tiene UNA linea respaldo= : revisa a mano.' }
  $r = $linea[0].Substring(9).Trim()
  if (Test-Path -LiteralPath $d) { Flujo-SinEnlaces $d }
  if ($r -ceq '(primera instalacion, sin respaldo)') {
    # Caso 2: no habia nada antes. Se retira todo lo instalado, pero solo si la marca es de una
    # instalacion real (commit= valido) y, si el destino tiene manifiesto, es de ese mismo commit.
    $lc = @(Get-Content -LiteralPath $marca | Where-Object { $_ -like 'commit=*' })
    if ($lc.Count -ne 1 -or $lc[0].Substring(7).Trim() -cnotmatch '^[0-9a-f]{40}$') { throw 'La marca no tiene UNA linea commit= valida: revisa a mano.' }
    $commitMarca = $lc[0].Substring(7).Trim()
    $man = Join-Path $d 'guardias\instalacion.json'
    if (Test-Path -LiteralPath $man) {
      $cm = (Get-Content -LiteralPath $man -Raw | ConvertFrom-Json).commit
      # Tiene que ser TEXTO de 40 hex e igual a la marca. (Con -ne, un booleano true a la izquierda "igualaria" cualquier SHA.)
      if (-not ($cm -is [string]) -or $cm -cnotmatch '^[0-9a-f]{40}$' -or -not [string]::Equals($cm, $commitMarca, [StringComparison]::Ordinal)) {
        throw "Lo instalado declara el commit '$cm' y la marca habla de $($commitMarca): revisa a mano."
      }
    }
    if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
    if (Test-Path -LiteralPath $d) { throw "No se pudo retirar $d (algun archivo bloqueado). Cierra Claude en todas las sesiones y repite." }
  } elseif ($r -match '^C:\\Program Files\\ClaudeCode\.respaldo-\d{8}-\d{6}-[0-9a-f]{8}$' -and (Test-Path -LiteralPath $r -PathType Container)) {
    # Caso 1: actualizacion. Se valida el respaldo, se restaura y se compara.
    $p = Flujo-Valida $r; if ($p) { throw "El respaldo no es valido: $p" }
    if (Test-Path -LiteralPath $d) { Get-ChildItem -LiteralPath $d -Recurse -Force -File | Where-Object { $_.Name -like '*.nuevo' -or $_.Name -like '*.restaurar' } | Remove-Item -Force }
    foreach ($a in $archivos) { New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $d $a)) | Out-Null; Copy-Item -LiteralPath (Join-Path $r $a) -Destination (Join-Path $d $a) -Force }
    Flujo-Proteger $d
    foreach ($a in $archivos) { if ((Get-FileHash -LiteralPath (Join-Path $r $a)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $d $a)).Hash) { throw "$a no coincide con el respaldo" } }
    $p = Flujo-Valida $d; if ($p) { throw "La restauracion no es valida: $p" }
  } else {
    throw "La linea respaldo= de la marca no es un caso conocido ($r): revisa a mano."
  }
  Remove-Item -LiteralPath $marca -Force
  'Recuperado y verificado. Ya puedes volver a instalar (paso 3 de "Instalar").'
} finally { if ($tengo) { $mutex.ReleaseMutex() }; $mutex.Dispose() }
}
```

**Antes de volver a instalar**, borra lo que haya quedado de la instalación cortada:
- la copia de instalación: `Remove-Item -Recurse -Force 'C:\Program Files\flujo-instalador-<12 primeros del SHA>'`;
- las carpetas `C:\Program Files\ClaudeCode.prep-*`.

**Volver a una versión anterior** (sin que haya fallado nada): crea a mano la marca, con una sola línea `respaldo=` y la ruta completa del respaldo que quieras (`C:\Program Files\ClaudeCode.respaldo-AAAAMMDD-HHMMSS-xxxxxxxx`), y corre el mismo bloque.

## Preparar `agentes` (punto 8c de `docs/ESTADO.md`)

**Por qué así.** El perfil de `agentes` lo controla `agentes`. Un administrador **no** debe cambiar permisos ni crear carpetas ahí, porque `agentes` podría tener preparado un enlace que redirija esa operación a otra parte, por ejemplo a tu perfil. Por eso:
1. primero **tú** compruebas que la clave es la del bot y anotas su huella;
2. `instalador` la deja en una "bandeja" que controlan los administradores, y solo le da lectura a `agentes` **si la huella coincide**;
3. la copia la hace **`agentes`, con sus propios permisos**, revisando los permisos de su carpeta **antes** de escribir.

El verificador siempre se descarga **de GitHub, en el commit aprobado** (el SHA de merge), nunca de una copia local.

1. **Desde `agentes`** (inicia sesión con él):
   - instala Orca, Claude Code, Codex, `uv`, `specify-cli`, Gitleaks y OSV-Scanner;
   - pon Orca en **Ask** y crea su propio `~/.wslconfig`;
   - inicia sesión en Claude y en Codex. **Nunca inicies sesión en GitHub** en ese usuario: ni con `gh`, ni con el navegador, ni con Orca.

   Después cierra sesión.
2. **Desde tu usuario, en PowerShell normal: comprobar la clave y anotar su huella.**

   ```powershell
   & {
   $ErrorActionPreference = 'Stop'
   $c = 'PEGA_AQUI_EL_SHA_COMPLETO'          # el mismo SHA de merge de la instalacion
   $clave = 'C:\Users\Angel Gabriel\.flujo\bot\flujo-bot-angelsit0.2026-11-30.private-key.pem'
   $v = Join-Path $env:TEMP ('verificar-bot-' + [guid]::NewGuid().ToString('N') + '.py')
   Invoke-WebRequest -UseBasicParsing -Uri "https://raw.githubusercontent.com/Angelsit0/flujo-proyectos-kit/$c/paso0/claude-gestionado/pruebas/verificar-bot.py" -OutFile $v
   uv run --no-project --with "pyjwt[crypto]" python -I $v $clave
   $codigo = $LASTEXITCODE
   Remove-Item -LiteralPath $v -Force
   if ($codigo -ne 0) { throw 'El verificador no termino en OK: no sigas.' }
   }
   ```

   Tiene que terminar en `OK`. **Anota la línea `SHA256 del archivo de la clave`**: es la huella. Cierra sesión.
3. **Desde `instalador`, PowerShell como administrador: dejar la clave en la bandeja.** Usa el nombre **exacto** (sin comodines) y la huella anotada. La lectura para `agentes` se concede **solo después** de comprobar la huella:

   ```powershell
   & {
   $ErrorActionPreference = 'Stop'
   $origen = 'C:\Users\Angel Gabriel\.flujo\bot\flujo-bot-angelsit0.2026-11-30.private-key.pem'
   $huella = 'PEGA_AQUI_LA_HUELLA_ANOTADA'
   $sidAg = (Get-LocalUser -Name 'agentes').SID.Value
   $man = Get-Content 'C:\Program Files\ClaudeCode\guardias\instalacion.json' -Raw | ConvertFrom-Json
   if (-not ($man.agentes -is [string]) -or $sidAg -cne $man.agentes) { throw "El SID de 'agentes' ($sidAg) no es el de la instalacion ($($man.agentes))." }
   $ic = "$env:SystemRoot\System32\icacls.exe"
   $b = "$env:ProgramFiles\flujo-traspaso-" + [guid]::NewGuid().ToString('N').Substring(0, 8)
   New-Item -ItemType Directory -Path $b | Out-Null
   & $ic $b /setowner '*S-1-5-32-544' /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls fallo' }
   & $ic $b /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls fallo' }
   $f = Join-Path $b 'bot.pem'
   Copy-Item -LiteralPath $origen -Destination $f
   $h = (Get-FileHash -LiteralPath $f).Hash
   if ($h -ne $huella.Trim().ToUpper()) { Remove-Item -Recurse -Force $b; throw "La huella no coincide ($h). No se dio acceso; bandeja borrada." }
   # Recien ahora, con la clave identificada: lectura para 'agentes' (carpeta solo para recorrerla; el archivo, lectura).
   & $ic $b /grant "*$($sidAg):(RX)" /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls fallo' }
   & $ic $f /grant "*$($sidAg):(R)" /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls fallo' }
   "Bandeja: $f"
   "Huella comprobada: $h"
   }
   ```

   Anota la ruta de la bandeja. Cierra sesión.
4. **Desde `agentes`, en PowerShell normal (sin administrador): copiar y verificar, todo en un solo bloque.**

   ```powershell
   & {
   $ErrorActionPreference = 'Stop'
   $c = 'PEGA_AQUI_EL_SHA_COMPLETO'               # el mismo SHA de merge
   $f = 'PEGA_AQUI_LA_RUTA_DE_LA_BANDEJA'         # ...\flujo-traspaso-xxxxxxxx\bot.pem
   $huella = 'PEGA_AQUI_LA_HUELLA_ANOTADA'
   $yo = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
   $permitidos = @($yo, 'S-1-5-18', 'S-1-5-32-544', 'S-1-3-4')   # S-1-3-4 = OWNER RIGHTS: el dueno, que se comprueba que seas tu
   function Flujo-Abierto([string]$ruta) {
     $i = Get-Item -LiteralPath $ruta -Force
     if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { return "$ruta es un enlace" }
     if ($i.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value -ne $yo) { return "$ruta no es tuyo" }
     $otros = @($i.GetAccessControl('Access').GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) | Where-Object { $_.AccessControlType -eq 'Allow' -and $permitidos -notcontains $_.IdentityReference.Value })
     if ($otros) { return "$ruta tambien lo pueden leer: " + (($otros | ForEach-Object { $_.IdentityReference.Value }) -join ', ') }
     return ''
   }
   $dest = Join-Path $env:USERPROFILE '.flujo\bot'
   foreach ($r in (Join-Path $env:USERPROFILE '.flujo'), $dest) { if (-not (Test-Path -LiteralPath $r)) { New-Item -ItemType Directory -Path $r | Out-Null } }
   foreach ($r in (Join-Path $env:USERPROFILE '.flujo'), $dest) { $p = Flujo-Abierto $r; if ($p) { throw "Antes de escribir la clave: $p" } }
   $k = Join-Path $dest 'flujo-bot.pem'
   $creado = $false; $fs = $null
   try {
     # 1) Huella de la clave de la bandeja, en memoria, ANTES de crear nada.
     $bytes = [IO.File]::ReadAllBytes($f)
     $sha = [Security.Cryptography.SHA256]::Create(); $hb = -join ($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString('X2') }); $sha.Dispose()
     if ($hb -ne $huella.Trim().ToUpper()) { throw 'La clave de la bandeja no coincide con la huella.' }
     # 2) Crear el archivo VACIO en exclusiva (falla si ya existe) y MANTENERLO abierto hasta terminar TODO.
     #    Mientras este abierto, nadie puede renombrarlo ni borrarlo (no se comparte 'Delete'); otros solo pueden leerlo.
     $fs = New-Object IO.FileStream($k, [IO.FileMode]::CreateNew, [Security.AccessControl.FileSystemRights]'Read, Write, ReadPermissions', [IO.FileShare]::Read, 4096, [IO.FileOptions]::WriteThrough)
     $creado = $true
     # 3) Dueno y permisos leidos del MISMO objeto abierto, antes del primer byte de la clave.
     $sec = $fs.GetAccessControl()
     if ($sec.GetOwner([Security.Principal.SecurityIdentifier]).Value -ne $yo) { throw 'Antes de escribir la clave: el archivo creado no es tuyo.' }
     $otros = @($sec.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) | Where-Object { $_.AccessControlType -eq 'Allow' -and $permitidos -notcontains $_.IdentityReference.Value })
     if ($otros) { throw ('Antes de escribir la clave: tambien lo podrian leer ' + (($otros | ForEach-Object { $_.IdentityReference.Value }) -join ', ')) }
     # 4) Escribir la clave por ese mismo objeto y releerla por el mismo objeto para comprobar la huella.
     $fs.Write($bytes, 0, $bytes.Length); $fs.Flush()
     $fs.Position = 0; $sha = [Security.Cryptography.SHA256]::Create(); $hw = -join ($sha.ComputeHash($fs) | ForEach-Object { $_.ToString('X2') }); $sha.Dispose()
     if ($hw -ne $huella.Trim().ToUpper()) { throw 'La copia no coincide con la huella.' }
     $p = Flujo-Abierto $k; if ($p) { throw $p }
     # 5) Verificador del commit aprobado, descargado de GitHub. Lee la clave por su ruta mientras sigue abierta.
     $v = Join-Path $env:TEMP ('verificar-bot-' + [guid]::NewGuid().ToString('N') + '.py')
     Invoke-WebRequest -UseBasicParsing -Uri "https://raw.githubusercontent.com/Angelsit0/flujo-proyectos-kit/$c/paso0/claude-gestionado/pruebas/verificar-bot.py" -OutFile $v
     uv run --no-project --with "pyjwt[crypto]" python -I $v $k
     $codigo = $LASTEXITCODE
     Remove-Item -LiteralPath $v -Force
     if ($codigo -ne 0) { throw 'El verificador no termino en OK.' }
     # 6) Todo bien: recien ahora se cierra.
     $fs.Dispose(); $fs = $null
   } catch {
     $motivo = $_.Exception.Message
     $limpieza = 'no se toco nada en agentes'
     if ($fs) {
       # Limpieza SOLO por el objeto creado: se vacia por ese mismo archivo abierto y se cierra.
       # No se borra nada por ruta (el nombre podria ser ya de otro archivo): queda vacio para revisarlo a mano.
       $vaciado = $true
       try { $fs.SetLength(0); $fs.Flush() } catch { $vaciado = $false }
       $fs.Dispose(); $fs = $null
       if ($vaciado) { $limpieza = "la copia de agentes quedo VACIA en $($k): borrala a mano cuando revises" }
       else { $limpieza = "ATENCION: NO se pudo vaciar $($k) y la clave puede seguir ahi: revisa de inmediato que archivo ocupa esa ruta antes de borrarlo" }
     } elseif ($creado) {
       $limpieza = "ATENCION: se creo $($k) pero no se pudo seguir: revisalo a mano"
     }
     throw "Traspaso fallido; $limpieza. El original sigue intacto. Motivo: $motivo"
   }
   "OK: clave en $k, con la huella correcta, solo para ti, SYSTEM y Administradores, y verificada contra GitHub."
   }
   ```
5. **Limpiar**, solo si el paso 4 terminó en `OK`. Si algo falló, conserva el original. Si el paso 4 dejó un `flujo-bot.pem` **vacío** en `agentes`, bórralo a mano desde `agentes` después de revisarlo: el bloque no borra nada por ruta, para no tocar un archivo que no sea el suyo.
   - Desde `instalador`, borra la bandeja: `Remove-Item -Recurse -Force '<ruta de la bandeja sin \bot.pem>'`.
   - Desde **tu** usuario, borra el original, con su nombre exacto: `Remove-Item 'C:\Users\Angel Gabriel\.flujo\bot\flujo-bot-angelsit0.2026-11-30.private-key.pem'`.
6. Desde ahí, todo el trabajo del kit corre en `agentes`. Tu usuario queda solo para ti.

## Pendiente (no es de este paso)

- **Docker y el ejecutor:** `agentes` **no** está en `docker-users`. Quién usa el motor de Docker, y cómo se limita a `flujo probar` y `flujo verificar`, se decide al diseñar el ejecutor.
- Repetir en `agentes` las comprobaciones que hoy solo se hicieron en tu usuario: Orca en Ask, binarios, `.wslconfig` y memoria efectiva.
