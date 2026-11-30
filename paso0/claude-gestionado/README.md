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
| `crear-usuario-agentes.ps1` | Crea `agentes` como usuario **estándar** (solo en el grupo Usuarios) y muestra su SID. Si `agentes` ya existe, **no lo toca y se detiene**, salvo que confirmes su SID con `-AceptarExistente`. Siempre verifica que esté habilitado y que esté **solo** en Usuarios. Los grupos se buscan por SID |
| `instalar.ps1` | Solo corre en la cuenta `instalador`. Con `-SoloVerificar`, comprueba la cuenta, la carpeta y la copia. Sin él, instala: prepara y prueba la guardia, respalda, activa con reemplazo atómico, verifica y, si algo falla, restaura. Reconoce sus instalaciones anteriores por un manifiesto con hashes y exige que solo Administradores, SYSTEM y TrustedInstaller sean dueños o puedan escribir |

**Por qué no hay claves fijas** (`disableBypassPermissionsMode`, `disableAutoMode`, `deny`): el archivo gestionado vale para **todos** los usuarios de la PC, así que también afectarían al tuyo. La versión por usuario (registro `HKCU`) la puede modificar el propio usuario, así que no sirve como barrera ([documentación](https://code.claude.com/docs/en/managed-settings)).

## Probado

- **Guardia:** 27 de 27 casos, como usuario no exento y como exento. Entre ellos: los modos prohibidos, el JSON roto, el campo ausente, los comandos encadenados, `docker.exe` con ruta completa, `/usr/bin/docker` y `gh.exe` entre comillas.
- **Con Claude Code 2.1.332 real** (`pruebas/probar-con-claude.py`): 13 de 13. El hook va en la configuración de un proyecto temporal, así que no toca la PC. El probador:
  - lee los eventos reales de Claude (`stream-json`), no lo que responde el modelo;
  - exige que el último evento sea un `result` de éxito;
  - solo cuenta el intento de la **operación del caso** (ese archivo o ese comando);
  - exige que el error **empiece** con `PreToolUse:<herramienta> hook error`;
  - rechaza un intento posterior que haya funcionado;
  - guarda los eventos completos de cada caso como evidencia.

  | Caso | Resultado |
  |---|---|
  | Usuario no exento, modos `default`, `acceptEdits` y `plan` | Pasa |
  | Usuario no exento, modos `auto` y bypass; `docker --version` permitido en `allowedTools` | **Bloquea** (`guardia`) |
  | Exe inexistente (`hook-falla`); hook que se pasa del `timeout` (`hook-timeout`) | **Bloquea** (`onFailure: block` funciona) |
  | **Usuario exento** (el dueño), en bypass y con `docker` | Pasa: todo sigue igual que antes |
  | Sin hook (control) | Pasa: lo bloqueado arriba lo bloquea la guardia |

  **Hallazgo:** el hook tiene que llevar `command` **más `args`**. Sin `args`, Claude Code pasa el comando por una shell, la ruta con espacios (`Program Files`) se rompe y el hook falla. Como falla cerrado, eso bloquearía todo. `--guardia-modo` no lo usa la guardia: está para que Claude ejecute el programa directamente.
- **Actualización y restauración en Windows PowerShell 5.1** (`pruebas/probar-actualizacion.ps1`, sin administrador, sobre una instalación simulada): 0 fallos en 5 escenarios, una actualización normal y un fallo inducido en cada uno de los 4 archivos. En cada fallo quedan **exactamente** los archivos anteriores, comprobados por hash, la marca se retira y no quedan temporales. **Hallazgo:** en PowerShell 5.1, `[IO.File]::Replace(..., $null)` falla, porque `$null` llega como `""`. Por eso el instalador usa `NullString`.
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
if ($yo.Name -notmatch '\\instalador$') { throw "Esto se corre en la cuenta 'instalador' (estas como $($yo.Name))." }
if (-not ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abre PowerShell como administrador.' }
if (-not [Environment]::Is64BitProcess) { throw 'Usa Windows PowerShell de 64 bits.' }
if ($c -notmatch '^[0-9a-f]{40}$') { throw 'Pega el SHA COMPLETO (40 caracteres, en minusculas).' }
$ti = 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
if ((Get-Item -LiteralPath $env:ProgramFiles).GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value -ne $ti) { throw 'C:\Program Files no es de TrustedInstaller.' }
$git = "$env:ProgramFiles\Git\cmd\git.exe"; $env:GIT_CONFIG_NOSYSTEM = '1'; $env:GIT_CONFIG_GLOBAL = 'NUL'
$ic = "$env:SystemRoot\System32\icacls.exe"; $ps = "$PSHOME\powershell.exe"
$d = "$env:ProgramFiles\flujo-instalador-" + $c.Substring(0, 12)
if (Test-Path -LiteralPath $d) { throw "Ya existe $d. Revisalo y borralo a mano antes de seguir." }
function G { $o = & $git -c "safe.directory=$d" -C $d @args; if ($LASTEXITCODE) { throw "git $($args -join ' ') fallo." }; $o }
# A. Descargar, proteger y verificar la copia (no ejecuta nada del repo)
& $git clone --quiet --no-checkout https://github.com/Angelsit0/flujo-proyectos-kit.git $d; if ($LASTEXITCODE) { throw 'git clone fallo.' }
& $ic $d /setowner '*S-1-5-32-544' /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /setowner fallo.' }
& $ic $d /reset /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /reset fallo.' }
if ((G remote get-url origin).Trim() -ne 'https://github.com/Angelsit0/flujo-proyectos-kit.git') { throw 'Origen inesperado.' }
& $git -c "safe.directory=$d" -C $d merge-base --is-ancestor $c refs/remotes/origin/main
if ($LASTEXITCODE -eq 1) { throw "El commit $c no esta en main: aprueba y fusiona el PR primero." }; if ($LASTEXITCODE) { throw 'git merge-base fallo.' }
$null = G checkout --quiet $c
& $ic $d /setowner '*S-1-5-32-544' /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /setowner fallo.' }
& $ic $d /reset /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /reset fallo.' }
if ((G rev-parse HEAD).Trim() -ne $c) { throw 'HEAD no es el commit pedido.' }
$null = G fsck --full --strict --no-dangling
$null = G update-index -q --really-refresh
& $git -c "safe.directory=$d" -C $d diff-index --quiet $c --; if ($LASTEXITCODE) { throw 'La copia NO coincide con el commit.' }
if (G status --porcelain --ignored) { throw 'La copia tiene archivos de mas.' }
"Copia verificada en $c"
$s = "$d\paso0\claude-gestionado"
# Verificacion previa con el instalador ya verificado (cuenta, carpetas y copia), ANTES de crear nada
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
1. Solo corre en la cuenta `instalador`, como administrador. Comprueba `C:\Program Files` y se detiene si una instalación anterior quedó a medias (marca `C:\Program Files\ClaudeCode.instalando`).
2. Vuelve a verificar la copia: protegida, limpia, en el commit exacto y con ese commit en `main`. Verifica que `agentes` sea estándar.
3. Te pide escribir **SI** para confirmar que el usuario exento es el tuyo.
4. Se detiene ante cualquier política de Claude que **no** sea una instalación de este kit, reconocida por su manifiesto y sus hashes.
5. Prepara la guardia en una carpeta protegida y comprueba que `exentos.txt` tenga exactamente tu SID. Le corre los 27 casos como no exento, y el camino exento con una copia aparte.
6. Pone la marca de instalación en curso, respalda lo anterior y compara el respaldo con sus hashes.
7. Activa la configuración. La primera vez, renombra la carpeta preparada. En una actualización, reemplaza cada archivo de forma atómica, con el JSON al final: nunca queda sin configuración.
8. Verifica el manifiesto, que **solo** Administradores, SYSTEM y TrustedInstaller sean dueños o puedan escribir, y prueba la guardia instalada. Si todo cuadra, quita la marca.

Si algo falla antes de activar, **no cambia nada**. Si falla al activar o al verificar, **restaura lo anterior y lo compara con sus hashes**. Si ni la restauración cuadra, deja la marca puesta para que lo revises.

### 4. Después

1. **Cierra la ventana de PowerShell**: el bloque deja variables de entorno cambiadas en esa consola.
2. Sigue en `instalador` con el **traspaso de la clave del bot** (ver "Preparar `agentes`").
3. Cierra sesión y entra con **tu** usuario. Abre una sesión nueva de Claude y comprueba que funciona igual que antes.

**Para una actualización futura:** cierra sesión en tu usuario, entra como `instalador` y repite el paso 3 con el SHA nuevo. El instalador reconoce su instalación anterior por el manifiesto y la reemplaza con respaldo.

## Si algo sale mal

Todo esto se hace **desde `instalador`**, en PowerShell como administrador. Nunca desde una consola de administrador de tu usuario.

- **Desactivar la guardia:** `Rename-Item 'C:\Program Files\ClaudeCode\managed-settings.json' managed-settings.json.desactivado`. Desactiva la guardia al instante, sin Claude ni scripts.
- **Reactivarla:** `Rename-Item 'C:\Program Files\ClaudeCode\managed-settings.json.desactivado' managed-settings.json`. Mientras esté desactivada, el instalador no la reconoce y se detiene: reactívala antes de actualizar.
- **Volver a la versión anterior:** el instalador guarda la anterior en `C:\Program Files\ClaudeCode.respaldo-<fecha>-<id>`. Copia sus cuatro archivos sobre `C:\Program Files\ClaudeCode`. Después comprueba que los hashes coincidan con los de su `guardias\instalacion.json`: `Get-FileHash` sobre `modo.exe`, `exentos.txt` y `managed-settings.json`.
- **Si quedó a medias** (por ejemplo, se apagó la PC durante la instalación): queda la marca `C:\Program Files\ClaudeCode.instalando` y el siguiente intento se detiene. Revisa `C:\Program Files\ClaudeCode` y sus respaldos. Cuando esté en orden (o restaurado), borra la marca y vuelve a instalar.
- La guardia **falla cerrada**: si Claude Code no logra ejecutarla, bloquea las herramientas de **todos** los usuarios, también las tuyas. Por eso se prueba con Claude Code real antes de instalarla, y por eso desactivarla es solo renombrar el JSON.

## Preparar `agentes` (punto 8c de `docs/ESTADO.md`)

1. **Primer inicio de sesión de `agentes`:** entra una vez como `agentes` para que Windows cree su perfil. Cierra sesión.
2. **Traspaso de la clave del bot (desde `instalador`, PowerShell como administrador).** `agentes` no puede leer tu perfil, así que la copia la hace `instalador`:

   ```powershell
   $origen = 'C:\Users\Angel Gabriel\.flujo\bot'
   $destino = 'C:\Users\agentes\.flujo\bot'
   New-Item -ItemType Directory -Force $destino | Out-Null
   Copy-Item "$origen\*.pem" $destino
   icacls 'C:\Users\agentes\.flujo' /inheritance:r /grant:r 'agentes:(OI)(CI)F' 'SYSTEM:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' /T
   Get-FileHash "$origen\*.pem", "$destino\*.pem"
   ```

   Los dos hashes tienen que coincidir. Después, **borra la clave de tu usuario**: `Remove-Item 'C:\Users\Angel Gabriel\.flujo\bot\*.pem'`.
3. **Desde `agentes`:**
   - instala Orca, Claude Code, Codex, `uv`, `specify-cli`, Gitleaks y OSV-Scanner;
   - pon Orca en **Ask** y crea su propio `~/.wslconfig`;
   - inicia sesión en Claude y en Codex. **Nunca inicies sesión en GitHub** en ese usuario: ni con `gh`, ni con el navegador, ni con Orca;
   - comprueba que la clave del bot está en `C:\Users\agentes\.flujo\bot\`.
4. Desde ahí, todo el trabajo del kit corre en `agentes`. Tu usuario queda solo para ti.

## Pendiente (no es de este paso)

- **Docker y el ejecutor:** `agentes` **no** está en `docker-users`. Quién usa el motor de Docker, y cómo se limita a `flujo probar` y `flujo verificar`, se decide al diseñar el ejecutor.
- Repetir en `agentes` las comprobaciones que hoy solo se hicieron en tu usuario: Orca en Ask, binarios, `.wslconfig` y memoria efectiva.
