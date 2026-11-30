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

## Archivos

| Archivo | Qué hace |
|---|---|
| `managed-settings.json` | Se instala en `C:\Program Files\ClaudeCode\`. Solo pone la guardia `modo` antes de **cada** herramienta, con `onFailure: block` |
| `guardias/modo.cs` | Fuente de la guardia. El instalador la compila a `modo.exe` con el compilador de C# que trae Windows. Exime por SID, tomado del token de Windows, a quien instala. A cualquier otro usuario solo le acepta los modos `default`, `acceptEdits` y `plan`, y le aplica el filtro de comandos. Si no puede leer la entrada, niega |
| `pruebas/casos.json` y `pruebas/probar-guardia.ps1` | Los 27 casos de la guardia. El instalador los corre antes de activar, como usuario exento y como no exento |
| `crear-usuario-agentes.ps1` | Crea `agentes` como usuario **estándar** (solo en el grupo Usuarios) y muestra su SID. Si `agentes` ya existe, **no lo toca y se detiene**, salvo que confirmes su SID con `-AceptarExistente`. Siempre verifica que esté habilitado y que esté **solo** en Usuarios: ningún otro grupo. Los grupos se buscan por SID |
| `instalar.ps1` | Se corre desde la cuenta `instalador`. Verifica la copia, prepara y prueba la guardia, respalda y activa con reemplazo atómico, y restaura si algo falla. Reconoce sus instalaciones anteriores por un manifiesto con hashes y revisa que solo Administradores, SYSTEM y TrustedInstaller sean dueños o puedan escribir (ver abajo) |

**Por qué no hay claves fijas** (`disableBypassPermissionsMode`, `disableAutoMode`, `deny`): el archivo gestionado vale para **todos** los usuarios de la PC, así que también afectarían al tuyo. La versión por usuario (registro `HKCU`) la puede modificar el propio usuario, así que no sirve como barrera ([documentación](https://code.claude.com/docs/en/managed-settings)).

## Probado

- **Guardia:** 27 de 27 casos, como usuario no exento y como exento. Entre ellos: los modos prohibidos, el JSON roto, el campo ausente, los comandos encadenados, `docker.exe` con ruta completa, `/usr/bin/docker` y `gh.exe` entre comillas.
- **Con Claude Code 2.1.332 real** (`pruebas/probar-con-claude.py`): 13 de 13. El hook va en la configuración de un proyecto temporal, así que no toca la PC. El probador lee los eventos reales de Claude (`stream-json`), no lo que responde el modelo. Exige que el cliente termine bien y clasifica cada caso como `pasa`, `guardia`, `hook-falla`, `hook-timeout` o `error`; un `error` siempre cuenta como fallo.

  | Caso | Resultado |
  |---|---|
  | Usuario no exento, modos `default`, `acceptEdits` y `plan` | Pasa |
  | Usuario no exento, modos `auto` y bypass; `docker --version` permitido en `allowedTools` | **Bloquea**, con el mensaje de la guardia |
  | Exe inexistente (`hook-falla`); hook que se pasa del `timeout` (`hook-timeout`) | **Bloquea** (`onFailure: block` funciona) |
  | **Usuario exento** (el dueño), en bypass y con `docker` | Pasa: todo sigue igual que antes |
  | Sin hook (control) | Pasa: lo bloqueado arriba lo bloquea la guardia |

  **Hallazgo:** el hook tiene que llevar `command` **más `args`**. Sin `args`, Claude Code pasa el comando por una shell, la ruta con espacios (`Program Files`) se rompe y el hook falla. Como falla cerrado, eso bloquearía todo. `--guardia-modo` no lo usa la guardia: está para que Claude ejecute el programa directamente.

## Instalar

**Por qué desde otra cuenta.** Todo lo que se ejecuta como administrador **dentro de tu usuario** hereda tu entorno: variables (algunas, como `COR_PROFILER`, pueden inyectar código en cualquier programa .NET, también en PowerShell), configuración de Git, certificados y perfil. Un agente que trabajó en tu usuario pudo dejar algo ahí, y ninguna comprobación posterior lo detectaría. Por eso la instalación se hace desde una **cuenta de administrador nueva, `instalador`**, en la que nunca corrió un agente. La misma cuenta sirve para actualizaciones futuras.

### 1. Crear la cuenta `instalador` (una sola vez, sin consola)

Se hace con la interfaz de Windows, para no ejecutar nada como administrador desde tu usuario:

1. **Configuración → Cuentas → Otros usuarios → Agregar cuenta**.
2. **"No tengo los datos de inicio de sesión de esta persona" → "Agregar un usuario sin cuenta Microsoft"**.
3. Nombre: `instalador`. Ponle una contraseña larga y guárdala.
4. De vuelta en **Otros usuarios**, entra en `instalador` → **Cambiar el tipo de cuenta → Administrador**.

### 2. Preparar el momento

1. Ten a mano el **SHA completo del commit de merge** del PR fusionado (40 caracteres). En GitHub, entra al PR → "merged commit `abc1234`" → copia el SHA completo de la página del commit. Puedes anotarlo desde el celular.
2. Cierra **todas** las sesiones de Claude, Codex y Orca de tu usuario y **cierra sesión** en Windows (no basta con cambiar de usuario).
3. Inicia sesión como **`instalador`**.

### 3. Instalar (desde `instalador`)

Abre **Inicio → escribe `PowerShell` → clic derecho en "Windows PowerShell" → Ejecutar como administrador**. Pega **todo** el bloque de abajo de una vez, después de cambiar las dos líneas de arriba: el SHA y tu usuario de Windows. El bloque se detiene en el primer error.

```powershell
& {
$c = 'PEGA_AQUI_EL_SHA_COMPLETO'          # SHA de 40 caracteres del commit de merge
$tuUsuario = 'Angel Gabriel'              # tu usuario personal de Windows (el que queda exento)
$aceptarAgentes = ''                      # solo si 'agentes' ya existia y lo reconoces: su SID
$ErrorActionPreference = 'Stop'
$env:PSModulePath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\Modules"
if ($c -notmatch '^[0-9a-f]{40}$') { throw 'Pega el SHA COMPLETO (40 caracteres, en minusculas).' }
$git = "$env:ProgramFiles\Git\cmd\git.exe"; $env:GIT_CONFIG_NOSYSTEM = '1'; $env:GIT_CONFIG_GLOBAL = 'NUL'
$ic = "$env:SystemRoot\System32\icacls.exe"; $ps = "$PSHOME\powershell.exe"
$d = "$env:ProgramFiles\flujo-instalador-" + $c.Substring(0, 12)
if (Test-Path -LiteralPath $d) { throw "Ya existe $d. Revisalo y borralo a mano antes de seguir." }
# A. Descargar, proteger y verificar la copia (no ejecuta nada del repo)
& $git clone --quiet --no-checkout https://github.com/Angelsit0/flujo-proyectos-kit.git $d; if ($LASTEXITCODE) { throw 'git clone fallo.' }
& $ic $d /setowner '*S-1-5-32-544' /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /setowner fallo.' }
& $ic $d /reset /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /reset fallo.' }
& $git -c "safe.directory=$d" -C $d checkout --quiet $c; if ($LASTEXITCODE) { throw 'git checkout fallo.' }
& $ic $d /setowner '*S-1-5-32-544' /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /setowner fallo.' }
& $ic $d /reset /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /reset fallo.' }
& $git -c "safe.directory=$d" -C $d fsck --full --strict --no-dangling; if ($LASTEXITCODE) { throw 'git fsck fallo.' }
& $git -c "safe.directory=$d" -C $d update-index -q --really-refresh; if ($LASTEXITCODE) { throw 'git update-index fallo.' }
& $git -c "safe.directory=$d" -C $d diff-index --quiet $c --; if ($LASTEXITCODE) { throw 'La copia NO coincide con el commit.' }
$extra = & $git -c "safe.directory=$d" -C $d status --porcelain --ignored; if ($LASTEXITCODE) { throw 'git status fallo.' }
if ($extra) { throw "La copia tiene archivos de mas: $extra" }
"Copia verificada en $c"
$s = "$d\paso0\claude-gestionado"
# B. Crear o verificar el usuario 'agentes' (te pide su contrasena si es nuevo)
$argsB = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$s\crear-usuario-agentes.ps1")
if ($aceptarAgentes) { $argsB += @('-AceptarExistente', $aceptarAgentes) }
& $ps @argsB; if ($LASTEXITCODE) { throw 'crear-usuario-agentes fallo.' }
$sidAgentes = (Get-LocalUser -Name 'agentes').SID.Value
# C. Instalar la guardia (te pide escribir SI para confirmar tu usuario)
& $ps -NoProfile -ExecutionPolicy Bypass -File "$s\instalar.ps1" -Commit $c -SidAgentes $sidAgentes -UsuarioExento $tuUsuario
if ($LASTEXITCODE) { throw 'instalar fallo.' }
Remove-Item -LiteralPath $d -Recurse -Force
"TODO LISTO. Copia de instalacion borrada."
}
```

`instalar.ps1` hace esto, en orden:
1. Se niega a correr desde tu usuario o desde `agentes`.
2. Vuelve a verificar la copia: protegida, limpia, en el commit exacto y con ese commit en `main`. También verifica que `agentes` sea estándar.
3. Te pide escribir **SI** para confirmar que el usuario exento es el tuyo.
4. Se detiene ante cualquier política de Claude que **no** sea una instalación de este kit, reconocida por su manifiesto y sus hashes.
5. Prepara la guardia en una carpeta protegida y le corre los 27 casos.
6. Respalda lo anterior y verifica el respaldo.
7. Activa la configuración, con `managed-settings.json` al final. En una actualización, cada archivo se reemplaza de forma atómica, así que nunca queda sin configuración.
8. Verifica que **solo** Administradores, SYSTEM y TrustedInstaller puedan ser dueños o escribir.

Si algo falla antes de activar, **no cambia nada**. Si falla al activar o al verificar, **restaura lo anterior y verifica la restauración**.

### 4. Después

1. En la ventana de `instalador`, desactiva la cuenta hasta la próxima actualización: `net user instalador /active:no`.
2. Cierra sesión y entra con **tu** usuario. Abre una sesión nueva de Claude y comprueba que funciona igual que antes.
3. Sigue con el punto 8c de `docs/ESTADO.md`: preparar el usuario `agentes`.

**Para una actualización futura:** reactiva `instalador` desde una cuenta de administrador con `net user instalador /active:yes` y repite los pasos 2 y 3 con el SHA nuevo. El instalador reconoce su instalación anterior por el manifiesto y la reemplaza con respaldo.

## Si algo sale mal

- **Desactivar la guardia:** como administrador, borra `C:\Program Files\ClaudeCode\managed-settings.json`. No hace falta Claude ni ningún script.
- **Volver a la versión anterior:** el instalador guarda la anterior en `C:\Program Files\ClaudeCode.respaldo-<fecha>-<id>`. Copia sus cuatro archivos sobre `C:\Program Files\ClaudeCode`.
- **Si quedó a medias** (por ejemplo, se apagó la PC durante la instalación): el siguiente intento se detiene y avisa. Revisa `C:\Program Files\ClaudeCode*` a mano antes de volver a instalar.
- La guardia **falla cerrada**: si Claude Code no logra ejecutarla, bloquea las herramientas de **todos** los usuarios, también las tuyas. Por eso se prueba con Claude Code real antes de instalarla, y por eso borrar el JSON la desactiva al instante.

## Después de instalar: preparar `agentes` (punto 8c de `docs/ESTADO.md`)

- Inicia sesión en Windows como `agentes` e instala ahí Orca, Claude Code, Codex, `uv`, `specify-cli`, Gitleaks y OSV-Scanner. Pon Orca en **Ask** y crea su propio `~/.wslconfig`.
- Inicia sesión en Claude y en Codex. **Nunca inicies sesión en GitHub** en ese usuario: ni con `gh`, ni con el navegador, ni con Orca.
- Mueve la clave del bot a `C:\Users\agentes\.flujo\bot\` y **bórrala de tu usuario** (`C:\Users\Angel Gabriel\.flujo\bot\`).
- Desde ahí, todo el trabajo del kit corre en `agentes`. Tu usuario queda solo para ti.

## Pendiente (no es de este paso)

- **Docker y el ejecutor:** `agentes` **no** está en `docker-users`. Quién usa el motor de Docker, y cómo se limita a `flujo probar` y `flujo verificar`, se decide al diseñar el ejecutor.
- Repetir en `agentes` las comprobaciones que hoy solo se hicieron en tu usuario: Orca en Ask, binarios, `.wslconfig` y memoria efectiva.
