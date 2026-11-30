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
| `crear-usuario-agentes.ps1` | Crea `agentes` como usuario **estándar**, o verifica uno que ya exista sin modificarlo. Se detiene si es administrador, está deshabilitado o pertenece a `docker-users`. Los grupos se buscan por SID |
| `instalar.ps1` | Instalación con respaldo, pruebas previas, activación al final y revisión de permisos (ver abajo) |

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

## Instalar (como administrador, con **tu** usuario)

**No uses tu carpeta de trabajo**, porque un agente pudo cambiarla. Descarga una copia limpia del commit que aprobaste:

1. En el PR fusionado, copia el **SHA del commit de merge**. Aparece en GitHub como "merged commit `abc1234`".
2. Abre **PowerShell como administrador** y pega, cambiando el SHA:

```powershell
$c = 'PEGA_AQUI_EL_SHA'
$d = "$env:ProgramFiles\flujo-instalador"
if (Test-Path $d) { Remove-Item -Recurse -Force $d }
git clone --quiet https://github.com/Angelsit0/flujo-proyectos-kit.git $d
git -C $d checkout --quiet $c
powershell -ExecutionPolicy Bypass -File "$d\paso0\claude-gestionado\crear-usuario-agentes.ps1"
powershell -ExecutionPolicy Bypass -File "$d\paso0\claude-gestionado\instalar.ps1" -Commit $c
```

`instalar.ps1`:
- comprueba que la copia está limpia, en ese commit, y que el commit ya está en `main`;
- te pide escribir **SI** para confirmar que el usuario exento es el tuyo;
- prepara y prueba la guardia;
- respalda lo anterior;
- activa la configuración al final;
- verifica que ni Usuarios, ni Usuarios autenticados, ni Todos, ni `agentes` puedan escribir en `C:\Program Files\ClaudeCode`.

Si algo falla antes de activar, **no cambia nada**.

3. Cierra **todas** las sesiones de Claude Code y abre una nueva.
4. Borra la copia de instalación: `Remove-Item -Recurse -Force "$env:ProgramFiles\flujo-instalador"`.

## Si algo sale mal

- **Desactivar:** como administrador, borra `C:\Program Files\ClaudeCode\managed-settings.json`. No hace falta Claude para esto.
- **Restaurar lo anterior:** el instalador deja la instalación previa en `C:\Program Files\ClaudeCode.respaldo-<fecha>`.
- La guardia falla cerrada: si Claude Code no logra ejecutarla, bloquea las herramientas de **todos** los usuarios, también las tuyas. Por eso se prueba con Claude Code real antes de instalarla.

## Pendiente (no es de este paso)

- **Docker y el ejecutor:** `agentes` **no** está en `docker-users`. Quién usa el motor de Docker, y cómo se limita a `flujo probar` y `flujo verificar`, se decide al diseñar el ejecutor.
- Repetir en `agentes` las comprobaciones que hoy solo se hicieron en tu usuario: Orca en Ask, binarios, `.wslconfig` y memoria efectiva.
