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
| `instalar.ps1` | Instalación verificada, con respaldo, pruebas antes de activar, activación al final, restauración automática y revisión de dueño y permisos (ver abajo) |

**Por qué no hay claves fijas** (`disableBypassPermissionsMode`, `disableAutoMode`, `deny`): el archivo gestionado vale para **todos** los usuarios de la PC, así que también afectarían al tuyo. La versión por usuario (registro `HKCU`) la puede modificar el propio usuario, así que no sirve como barrera ([documentación](https://code.claude.com/docs/en/managed-settings)).

## Probado

- **Guardia:** 27 de 27 casos, como usuario no exento y como exento. Entre ellos: los modos prohibidos, el JSON roto, el campo ausente, los comandos encadenados, `docker.exe` con ruta completa, `/usr/bin/docker` y `gh.exe` entre comillas.
- **Con Claude Code 2.1.332 real** (`pruebas/probar-con-claude.py`): 13 de 13. El hook va en la configuración de un proyecto temporal, así que no toca la PC.

  | Caso | Resultado |
  |---|---|
  | Usuario no exento, modos `default`, `acceptEdits` y `plan` | Pasa |
  | Usuario no exento, modos `auto` y bypass; `docker --version` permitido en `allowedTools` | **Bloquea**, con el mensaje de la guardia |
  | Exe inexistente; hook que se pasa del `timeout` | **Bloquea** (`onFailure: block` funciona) |
  | **Usuario exento** (el dueño), en bypass y con `docker` | Pasa: todo sigue igual que antes |
  | Sin hook (control) | Pasa: lo bloqueado arriba lo bloquea la guardia |

  **Hallazgo:** el hook tiene que llevar `command` **más `args`**. Sin `args`, Claude Code pasa el comando por una shell, la ruta con espacios (`Program Files`) se rompe y el hook falla. Como falla cerrado, eso bloquearía todo. `--guardia-modo` no lo usa la guardia: está para que Claude ejecute el programa directamente.

## Instalar

Lo haces **tú solo, con tu usuario, sin ningún agente activo**. Un agente que trabajó en tu usuario pudo dejar algo en tu carpeta de trabajo, en tu perfil de PowerShell, en tu configuración de Git o en tus módulos. Este procedimiento no ejecuta nada de eso como administrador.

**Antes de empezar:**
1. Cierra **todas** las sesiones de Claude, Codex y Orca de tu usuario, incluida la del coordinador.
2. En el PR ya fusionado, copia el **SHA completo del commit de merge** (40 caracteres). En GitHub aparece como "merged commit `abc1234…`": tócalo y copia el SHA completo de la página del commit.

**Abrir PowerShell como administrador y SIN perfil:** tecla Windows + R, escribe `powershell -NoProfile` y presiona **Ctrl + Shift + Enter**. Acepta el aviso de administrador.

**Paso A: descargar y verificar la copia.** Pega esto, cambiando el SHA. No ejecuta ningún script del repo: solo descarga, protege y comprueba que los archivos son exactamente los del commit.

```powershell
$ErrorActionPreference = 'Stop'
$env:PSModulePath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\Modules"
$c = 'PEGA_AQUI_EL_SHA_COMPLETO'
if ($c -notmatch '^[0-9a-f]{40}$') { throw 'Pega el SHA COMPLETO (40 caracteres, en minusculas).' }
$git = "$env:ProgramFiles\Git\cmd\git.exe"; $env:GIT_CONFIG_NOSYSTEM = '1'; $env:GIT_CONFIG_GLOBAL = 'NUL'
$ic = "$env:SystemRoot\System32\icacls.exe"
$d = "$env:ProgramFiles\flujo-instalador-" + $c.Substring(0, 12)
if (Test-Path -LiteralPath $d) { throw "Ya existe $d. Revisalo y borralo a mano antes de seguir." }
& $git clone --quiet --no-checkout https://github.com/Angelsit0/flujo-proyectos-kit.git $d; if ($LASTEXITCODE) { throw 'git clone fallo.' }
& $git -c "safe.directory=$d" -C $d checkout --quiet $c; if ($LASTEXITCODE) { throw 'git checkout fallo.' }
& $ic $d /setowner '*S-1-5-32-544' /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /setowner fallo.' }
& $ic $d /reset /T /C /Q | Out-Null; if ($LASTEXITCODE) { throw 'icacls /reset fallo.' }
& $git -c "safe.directory=$d" -C $d fsck --full --strict --no-dangling; if ($LASTEXITCODE) { throw 'git fsck fallo.' }
& $git -c "safe.directory=$d" -C $d update-index --really-refresh *> $null
& $git -c "safe.directory=$d" -C $d diff-index --quiet $c --; if ($LASTEXITCODE) { throw 'La copia NO coincide con el commit.' }
if (& $git -c "safe.directory=$d" -C $d status --porcelain --ignored) { throw 'La copia tiene archivos de mas.' }
$ps = "$PSHOME\powershell.exe"; $s = "$d\paso0\claude-gestionado"
"Copia verificada en $c"
```

**Paso B: crear el usuario `agentes`.** Te pide la contraseña para `agentes` y al final muestra su **SID**: cópialo.

```powershell
& $ps -NoProfile -ExecutionPolicy Bypass -File "$s\crear-usuario-agentes.ps1"; if ($LASTEXITCODE) { throw 'crear-usuario-agentes fallo.' }
```

**Paso C: instalar la guardia.** Pega el SID del paso B:

```powershell
& $ps -NoProfile -ExecutionPolicy Bypass -File "$s\instalar.ps1" -Commit $c -SidAgentes 'PEGA_AQUI_EL_SID'; if ($LASTEXITCODE) { throw 'instalar fallo.' }
```

`instalar.ps1` hace esto, en orden:
1. Vuelve a verificar la copia: que esté protegida, limpia, en el commit exacto, que ese commit esté en `main`, y que el usuario `agentes` sea estándar y tenga ese SID.
2. Te pide escribir **SI** para confirmar que el usuario exento es el tuyo.
3. Se detiene si encuentra otra política de Claude.
4. Prepara la guardia en una carpeta protegida y le corre los 27 casos.
5. Respalda lo anterior.
6. Activa la configuración, con `managed-settings.json` al final.
7. Verifica que **nadie** salvo Administradores y SYSTEM pueda escribir en `C:\Program Files\ClaudeCode`, ni siquiera tu usuario sin elevar.

Si algo falla antes de activar, **no cambia nada**. Si falla al activar o al verificar, **restaura lo anterior**.

**Después:**
1. Borra la copia: `Remove-Item -Recurse -Force $d`.
2. Abre una sesión nueva de Claude en tu usuario y comprueba que funciona igual.
3. Sigue con el punto 8c de `docs/ESTADO.md`: preparar el usuario `agentes`.

## Si algo sale mal

- **Desactivar:** como administrador, borra `C:\Program Files\ClaudeCode\managed-settings.json`. No hace falta Claude para esto.
- **Restaurar lo anterior:** el instalador deja la instalación previa en `C:\Program Files\ClaudeCode.respaldo-<fecha>`.
- La guardia falla cerrada: si Claude Code no logra ejecutarla, bloquea las herramientas de **todos** los usuarios, también las tuyas. Por eso se prueba con Claude Code real antes de instalarla.

## Después de instalar: preparar `agentes` (punto 8c de `docs/ESTADO.md`)

- Inicia sesión en Windows como `agentes` e instala ahí Orca, Claude Code, Codex, `uv`, `specify-cli`, Gitleaks y OSV-Scanner. Pon Orca en **Ask** y crea su propio `~/.wslconfig`.
- Inicia sesión en Claude y en Codex. **Nunca inicies sesión en GitHub** en ese usuario: ni con `gh`, ni con el navegador, ni con Orca.
- Mueve la clave del bot a `C:\Users\agentes\.flujo\bot\` y **bórrala de tu usuario** (`C:\Users\Angel Gabriel\.flujo\bot\`).
- Desde ahí, todo el trabajo del kit corre en `agentes`. Tu usuario queda solo para ti.

## Pendiente (no es de este paso)

- **Docker y el ejecutor:** `agentes` **no** está en `docker-users`. Quién usa el motor de Docker, y cómo se limita a `flujo probar` y `flujo verificar`, se decide al diseñar el ejecutor.
- Repetir en `agentes` las comprobaciones que hoy solo se hicieron en tu usuario: Orca en Ask, binarios, `.wslconfig` y memoria efectiva.
