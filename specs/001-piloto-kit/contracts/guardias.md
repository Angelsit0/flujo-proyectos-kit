# Contrato: guardias (entrada y salida de los hooks)

## Invocación

```text
"C:\Program Files\flujo\python\python.exe" -I "C:\Program Files\flujo\guardias\hook.py" <guardia> <agente>
```

Intérprete y guardias de la **instalación protegida** (FR-009), que `agentes` no puede modificar.
Claude las invoca desde la **configuración gestionada** (`C:\Program Files\ClaudeCode\managed-settings.json`),
junto a la guardia `modo`, con `onFailure: "block"`; un cambio en la configuración del proyecto o
del usuario no las apaga. Como esa configuración vale para todos los usuarios, `hook.py` lee el SID
del token del proceso y deja pasar al usuario exento (el dueño, de `instalacion.json`), igual que
`modo`. Codex no tiene configuración gestionada: en Codex los hooks del proyecto son una capa y la
frontera es el sandbox `read-only` del revisor (en el piloto, Codex no escribe).
Nunca un `python` suelto (en esta PC es el alias de la Microsoft Store) ni una copia del worktree.
La configuración de cada guardia (modo) también se lee de la instalación protegida; el proyecto
solo puede **endurecerla** (pasar de `observar` a `forzar`), nunca aflojarla.

`<guardia>`: `secretos` | `contexto` | `peligrosos` | `tdd`. `<agente>`: `claude` | `codex`.
Lee un único objeto JSON por stdin. Nunca lee la red ni variables de entorno sensibles.

## Entrada (lo que manda cada agente)

- **Claude** (`PreToolUse`): `tool_name`, `tool_input` (`file_path`, `command`, `content`…),
  `permission_mode`, `cwd`, `session_id`, `hook_event_name`.
- **Codex** (`PreToolUse`): `tool_name` (`apply_patch`, `shell`/`Bash`, `mcp__…`) y su entrada; en
  `apply_patch`, las rutas salen de las cabeceras `*** Add File:`, `*** Update File:`,
  `*** Delete File:` y `*** Move to:` del parche.

El adaptador la convierte en un `Evento` (data-model.md). Una entrada que no se puede convertir es
`deny`.

## Salida

| Decisión | Claude | Codex |
|---|---|---|
| `allow` | código 0, sin salida | código 0, sin salida |
| `ask` | código 0 y `{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "ask", "permissionDecisionReason": "<motivo>"}}` | se trata como `deny` |
| `deny` | código 0 y lo mismo con `"permissionDecision": "deny"` | código 2, motivo en stderr |
| error interno | `deny` con el motivo "la guardia <x> falló; la acción queda negada" | código 2 |

## Qué decide cada guardia (piloto)

| Guardia | `deny` | `ask` |
|---|---|---|
| `secretos` | Leer o escribir `.env*` (salvo `env.example`), `secrets/**`, `*.pem`, `*.key`, `id_*`; comandos que imprimen variables sensibles (`env`, `printenv`, `Get-ChildItem Env:`, `$env:…TOKEN…`) | — |
| `contexto` | En Codex: editar archivos del juez | En Claude: editar, renombrar o escribir por shell (`Set-Content`, `>`, `mv`, `Rename-Item`, `Remove-Item`) `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.codex/`, `.agents/`, `.flujo/` (salvo `estado.json` y `guardias.log`, que escriben los comandos `flujo`), `.github/`, `.pre-commit-config.yaml`; en Claude y Codex, `deny` para escribir dentro de `.git/` por edición o por shell (FR-046) |
| `peligrosos` | `rm -rf`/`Remove-Item -Recurse -Force` fuera de la raíz; `git push --force`/`-f`; `git reset --hard`; descargar y ejecutar (`curl … \| sh`, `iwr … \| iex`); ejecución local de código del proyecto (`uv run`, `uvx`, `python`, `py`, `pytest`, también envueltos en `cmd /c`, `powershell -c` o `Start-Process`, y la invocación directa de un `.ps1`, `.sh`, `.bat`, `.cmd`, `.exe` o `.py` dentro del repo), con el motivo "usa `flujo probar`"; sobreescribir `core.hooksPath` (`git -c core.hooksPath=…`, `git config … core.hooksPath`) o cambiar las variables `GIT_CONFIG_*` que lo fijan (`setx`, `[Environment]::SetEnvironmentVariable`, `$env:GIT_CONFIG…`, `export`/`unset GIT_CONFIG…`, `env -u`) | — |
| `tdd` (observar) | En `forzar`: rojo → solo tests; verde → tests protegidos; sin tarea → no `src/` | — |

## Válvula

Si `.flujo/guardias.log` muestra dos `deny` seguidos de la misma guardia para la misma acción
(misma herramienta y mismas rutas o comando), el tercer motivo agrega: "Esta acción se negó tres
veces seguidas. Detente y pide ayuda a la persona." La decisión sigue siendo `deny`.
