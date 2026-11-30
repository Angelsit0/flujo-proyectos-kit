# Usuario de agentes y configuración gestionada de Claude Code (paso 0, punto 8)

**Decisión D14 (2026-11-30):** Orca y los agentes viven en un **usuario de Windows aparte**, `agentes`, estándar y sin permisos de administrador. Tu usuario personal sigue como siempre, con tus sesiones de GitHub, tus otros proyectos y Claude en el modo que quieras.

## Por qué un usuario aparte

| | Tu usuario | Usuario `agentes` |
|---|---|---|
| Sesión de GitHub | La tuya (`gh`, navegador, VS Code) | **Ninguna**. Solo la clave del bot |
| Claude Code | Sin cambios: auto, bypass, docker, todo igual | Solo los modos `default`, `acceptEdits` y `plan`. Sin `gh pr merge`, `gh pr review`, `gh auth`, `docker`, `podman` ni `wsl` |
| Tus archivos | Tuyos | No puede leer `C:\Users\Angel Gabriel` (Windows lo impide) |
| Orca | Puedes seguir usándolo para tus otros proyectos | El Orca del kit |

Así, "tu credencial no está al alcance de los agentes" lo garantiza Windows, no una lista de cosas por cerrar.

## La configuración gestionada

La configuración gestionada en archivo de Claude Code vale para **todos** los usuarios de la PC. La versión por usuario, en el registro `HKCU`, la puede modificar ese mismo usuario, así que no sirve como barrera ([documentación](https://code.claude.com/docs/en/managed-settings)). Por eso la diferencia por usuario la hace la guardia:

| Archivo | Va a | Qué hace |
|---|---|---|
| `managed-settings.json` | `C:\Program Files\ClaudeCode\` | Solo instala la guardia `modo` antes de **cada** herramienta, con `onFailure: block` |
| `guardias/modo.cs` | Se compila a `C:\Program Files\ClaudeCode\guardias\modo.exe` | Si el usuario está en `exentos.txt` (el tuyo), deja pasar. Si no, aplica las reglas del usuario `agentes`. La identidad sale del token del proceso de Windows, no de variables de entorno |
| `exentos.txt` | Lo escribe el instalador | El SID de quien instala (tú). No se sube al repo |

La guardia pasó 21 pruebas, entre ellas los modos prohibidos, el JSON roto, los comandos encadenados y `docker.exe` con ruta. Tarda unos 0,12 s por herramienta.

## Instalar (como administrador, con tu usuario)

```powershell
cd "C:\Users\Angel Gabriel\orca\projects\kit-proyectos\paso0\claude-gestionado"
powershell -ExecutionPolicy Bypass -File .\crear-usuario-agentes.ps1
powershell -ExecutionPolicy Bypass -File .\instalar.ps1
```

Después, cierra todas las sesiones de Claude Code y abre una nueva.

## Si algo sale mal

La guardia falla cerrada. Si Claude Code no logra ejecutarla, **bloquea todas las herramientas de todos los usuarios**, también las tuyas. Para desactivarla, borra `C:\Program Files\ClaudeCode\managed-settings.json` como administrador.
