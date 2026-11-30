# Configuración gestionada de Claude Code (paso 0, punto 8)

Es la capa que **nada por debajo puede anular** ([DISENO-KIT §7.4](../../docs/DISENO-KIT.md#74-perfiles-de-permisos-por-papel-los-impone-el-lanzador)). Vale para **todas** las sesiones de Claude Code de esta PC, en cualquier proyecto y con cualquier cuenta.

| Archivo | Va a | Qué hace |
|---|---|---|
| `managed-settings.json` | `C:\Program Files\ClaudeCode\` | Apaga el modo bypass (YOLO) y el modo auto. Niega `gh pr merge`, `gh pr review`, `gh auth`, `docker`, `podman` y `wsl` en Bash y PowerShell. Instala la guardia `modo` |
| `guardias/modo.ps1` | `C:\Program Files\ClaudeCode\guardias\` | Corre antes de **cada** herramienta. Solo deja pasar los modos `default`, `acceptEdits` y `plan`. Cualquier otro modo, o uno que no se pueda leer, bloquea la herramienta. Si la guardia misma falla, también bloquea (`onFailure: block`) |

**Instalar:** en PowerShell **como administrador**, desde esta carpeta: `powershell -ExecutionPolicy Bypass -File .\instalar.ps1`. Después hay que cerrar todas las sesiones de Claude Code y abrir una nueva.

**Efectos en el resto de tus proyectos:**

- Ninguna sesión de Claude puede usar el modo auto ni el bypass, tampoco fuera del kit.
- Claude no puede correr `docker`, `podman` ni `wsl` directamente. Tú sí, desde tu terminal. El ejecutor del kit los usa por dentro de `flujo probar` y `flujo verificar`.

**Desinstalar:** como administrador, borrar `C:\Program Files\ClaudeCode\`.
