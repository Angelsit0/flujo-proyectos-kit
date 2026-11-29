# Cómo trabajar con Orca: orquestador, workers, cuentas y puertas

> Para el piloto (v0.1), ver [PILOTO.md](PILOTO.md): un escritor Claude en Orca y el revisor Codex lanzado con `flujo revisar`.

Orca es el centro de mando del flujo. Esta guía explica **por qué Orca** y **cómo se organiza el trabajo** en él: quién coordina, quién ejecuta, con qué cuenta y modelo, dónde decides tú y qué se automatiza.

> Basado en Orca v1.4.281 (`orca --help`, `orca skills get orchestration`), en la investigación del 2026-11-27 y en la primera revisión real con Codex del 2026-11-28.

---

## 1. ¿Orca o algo mejor?

**Recomendación: seguir con Orca.** Es la mejor opción para tu caso por tres razones que las alternativas no cumplen juntas:

1. **Funciona bien en Windows.** Conductor es solo para Mac y Claude Squad depende de tmux.
2. **Mezcla Claude y Codex** en el mismo trabajo, cada worker con su cuenta, su modelo y su esfuerzo.
3. **Corre en tu máquina y en tu red.** El coordinador nuevo de Claude Code Projects corre solo en la nube: no llega a tu red local, a tus servidores internos ni a tus datos locales.

| | Orca | Claude Code Projects | Agent Teams | Conductor | Claude Squad | Nimbalyst |
|---|---|---|---|---|---|---|
| Windows | ✅ | ✅ (nube) | ✅ | ❌ Mac | ⚠️ WSL/tmux | ✅ |
| Claude + Codex juntos | ✅ | ❌ | ❌ | ✅ | ✅ | ✅ |
| Local (red de la oficina) | ✅ | ❌ nube | ✅ | ✅ | ✅ | ✅ |
| Tareas con dependencias | ✅ | ✅ | ✅ | ❌ | ❌ | ⚠️ kanban |
| Puertas de decisión humanas | ✅ `gate-create` | ⚠️ | ❌ | ❌ | ❌ | ❌ |
| Varias cuentas por agente | ✅ `account add` | ❌ | ❌ | ⚠️ | ⚠️ | ⚠️ |
| Automatizaciones programadas | ✅ | ⚠️ | ❌ | ❌ | ❌ | ❌ |
| Licencia | MIT | Propietario | Propietario | Propietario | AGPL | — |

**Advertencia de la comunidad:** más agentes no siempre es mejor. Una prueba de 35 ejecuciones en r/ClaudeCode (nov-2026) encontró **la misma calidad** con un agente con skills que con un equipo de subagentes, pero el equipo **costó un 62 % más y tardó el doble**. Otros, con monorepos grandes, ven lo contrario. Nuestra regla:

> **Paraleliza solo lo independiente.** Un worker por tarea `[P]` de Spec Kit, como mucho 3 o 4 a la vez según la memoria de la máquina (la guía de Orca habla de unos 4). Lo secuencial lo hace un solo agente.

---

## 2. Los papeles

```mermaid
flowchart LR
    U((Tú)) -- decide en las puertas --> C
    C[Coordinador<br/>Claude A · Opus 5.5 high<br/>worktree principal]
    C -- task + spec --> W1[Worker tests→código<br/>Claude B · Sonnet 5.5<br/>worktree hijo]
    C -- tarea P --> W2[Worker paralelo<br/>Codex · medium<br/>worktree hijo]
    C -- revisión --> R[Revisor<br/>Codex · high<br/>solo lectura]
    C -- mockups --> D[Diseñador<br/>Codex $imagegen]
    W1 -- worker_done --> C
    W2 -- worker_done --> C
    R -- hallazgos --> C
    D -- imágenes --> C
    C -- gate-create --> U
```

| Papel | Cuenta | Modelo | Dónde trabaja | Qué hace |
|---|---|---|---|---|
| **Coordinador** | Claude A | Opus 5.5, `high` | Worktree principal | Brief (grill-me), spec, plan, crea las tareas en Orca, abre las puertas, integra resultados. **No escribe código de producción** |
| **Worker TDD** | Claude B | Sonnet 5.5 (Opus si es complejo) | Worktree hijo por funcionalidad | **Dos despachos por tarea**: uno para la fase roja (commit `test:`) y otro, sobre el mismo worktree (`--worktree path:<worktree>`), para la verde (commit `feat:`). Nunca el mismo despacho |
| **Worker paralelo** | Codex | `gpt-6.2-sol`, `medium` (`high` si hay concurrencia) | Su propio worktree hijo | Tareas `[P]` de verdad independientes (sin contratos, esquemas ni recursos compartidos) |
| **Revisor cruzado** | Codex (o Claude, si escribió Codex) | `gpt-6.2-astra`, `high` (`xhigh` en migraciones y permisos) | **Sesión raíz de solo lectura**, lanzada con el perfil de [DISENO-KIT §7.4](DISENO-KIT.md#74-perfiles-de-permisos-por-papel-los-impone-el-lanzador) | Revisión de spec y de código. Recibe en el encargo el diff, la spec y los resultados del ejecutor |
| **Diseñador** | Codex | `gpt-6.1-terra` + `$imagegen` | Carpeta `docs/diseno/` | Mockups y assets; revisar capturas contra el diseño |
| **Rescate** | Codex | `gpt-6.2-astra`, `xhigh` | Primero solo lectura (diagnóstico); si corrige, worktree propio | Bugs atascados. Su arreglo lo revisa Claude |
| **Investigador** | Claude A o B | Haiku 5.5 | Subagente del coordinador (no worker de Orca) | Context7, last30days, búsqueda de bases open source |

Por qué el investigador es un **subagente** y no un worker de Orca: la guía de Orca dice que las búsquedas y lecturas dentro del mismo workspace se quedan en subagentes propios. Los workers de Orca son para trabajo que edita código, que necesita otro agente (Codex) o que necesita su propio worktree.

---

## 3. Cuentas

Orca guarda cuentas gestionadas por agente (`orca account list`). El flujo supone **dos cuentas de Claude y una de Codex**: con una de cada también funciona, pero con menos cuota.

Preparación (una vez, la haces tú porque pide iniciar sesión en el navegador):

```powershell
orca account list
orca account add --agent claude --label "claude-b"   # la segunda cuenta, en ventana privada
orca account add --agent codex  --label "codex"      # cuando tengas la suscripción
```

Cómo repartir el consumo:

- **Claude A** gasta poco pero caro: spec, revisión y coordinación con Opus.
- **Claude B** gasta mucho y más barato: implementación con Sonnet.
- **Codex** suma una tercera cuota: revisión, imágenes y tareas paralelas **acotadas**. La comunidad reporta que Codex rinde mejor en tareas de menos de unos 30 minutos; es una anécdota, no una regla: las tareas se dimensionan por alcance y criterio de aceptación, y el piloto mide su duración real.
- **Reservar cuota para la revisión:** antes de abrir workers o generar variantes visuales, se deja cuota suficiente en la cuenta que tiene que revisar. Una funcionalidad sin revisión no se puede fusionar. Los límites de uso de Codex y de ChatGPT se están unificando: el uso de ChatGPT descuenta de la misma cuota.
- **Privacidad de las cuentas:** revisa con regularidad los controles de datos (entrenamiento con tus conversaciones) en Claude y en Codex. Varios usuarios reportan que OpenAI volvió a activar el entrenamiento con chats de Codex sin avisar. Nunca pongas datos sensibles en los prompts.
- Si una cuenta llega al límite semanal, el coordinador reasigna la tarea a otra con `worker-start --task <id> --retry-of <dispatch>`.

---

## 4. Un ciclo completo en Orca

Ejemplo: la funcionalidad `003-registro-usuarios`.

| Paso | Quién | Comando de Orca (lo ejecuta el coordinador) |
|---|---|---|
| 1. Crear el Run | Coordinador | `orca orchestration run-create` (uno por funcionalidad) |
| 2. Spec | Coordinador | `/speckit-specify`, `/speckit-clarify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-analyze` en su propio chat |
| 3. Revisión cruzada de spec | Codex | El lanzador del kit: `flujo revisar --papel spec` → `codex exec --skip-git-repo-check -m gpt-6.2-astra -s read-only` desde una carpeta temporal, con la spec, el plan y los contratos **dentro del encargo**. No usar `worker-start --agent codex` mientras Orca tenga los permisos de agentes en YOLO |
| 4. **Puerta 1** | **Tú, en GitHub** | El coordinador abre (con la GitHub App) el PR de spec, plan y contratos. Primero `task-create` de la tarea de implementación (bloqueada) y después `gate-create --task <id>` como aviso. **El candado es el PR**: tú lo apruebas y fusionas, y la implementación parte de ese commit. Las puertas de Orca coordinan, no bloquean: el coordinador podría cerrarlas con `gate-resolve` |
| 5. Tareas en Orca | Coordinador | `task-create` por cada tarea de `tasks.md`, con `--deps` según el orden de Spec Kit |
| 6. Implementar | Claude B / Codex | `worker-start --task <id> --agent claude --model claude-sonnet-5-5 --worktree new-child --name 003-registro-usuarios`. Las tareas `[P]` van a Codex en otro worktree hijo. Orca registra **qué familia escribió** cada tarea |
| 7. Verificar y revisar | Ejecutor + la otra familia | El **ejecutor** corre `verificar` y los tests sobre el SHA, sin secretos. **Un** revisor principal de la familia que no escribió ese código lee el diff y los resultados; seguridad aparte |
| 8. PR + CI | GitHub App del kit | El PR lo abre la GitHub App (la única credencial de GitHub en el usuario de Windows de los agentes), para que tú puedas aprobarlo. La rama `main` tiene el ruleset de [DISENO-KIT §8.3](DISENO-KIT.md#83-las-puertas-de-punta-a-punta) |
| 9. **Puerta 2** | **Tú, en GitHub** | Orca solo avisa (`gate-create --question "El PR #N está listo en el SHA <sha>"`). **Tú apruebas y fusionas desde el celular (GitHub Mobile) u otro usuario de Windows**; el coordinador y el bot nunca fusionan (ruleset B). Un commit que cambia el diff anula tu aprobación; si cambia el SHA sin cambiar el diff (un rebase), `flujo` repite ejecutor y revisión |
| 10. Cierre | Coordinador | `worker-release` de los workers; registro de tareas repetidas |

Reglas de Orca que el kit respeta (de su guía oficial):

- Los specs largos van en archivo (`--spec-file`), **nunca** en heredoc: pueden colgar la terminal.
- No sondear: Orca despierta al coordinador cuando un worker termina (`worker_done`).
- Si `worker-start` falla, no se reintenta a ciegas: se lee `failedStage`.
- Un worker reporta con `worker_done`; un fallo reportado nunca se marca como completado.

---

## 5. Automatizaciones útiles (`orca automations`)

| Automatización | Cuándo | Agente | Para qué |
|---|---|---|---|
| **Vigía de seguridad de plataformas adoptadas** | Diario | Codex, `low` | Si el proyecto adopta una plataforma (Fase 1.5), revisa los avisos y commits de seguridad de su versión y avisa si hay que actualizar. Algunas plataformas solo avisan a sus clientes de pago |
| **Auditoría de dependencias** | Semanal | Codex, `low` | OSV-Scanner + Trivy sobre cada repo; abre un issue si hay hallazgos |
| **Cerebro al día** | Semanal | Claude, Haiku | Ejecuta `verificar.mjs` del cerebro y lista lo que falta registrar |
| **Cosecha de skills** | Al cerrar un Run | Claude, Sonnet | Lee `.flujo/registro.md` y propone skills nuevas |

---

## 6. Seguridad dentro de Orca

- **Workers con lo mínimo:** cada spec dice qué carpetas puede editar. El revisor es de solo lectura.
- **Contenido externo = datos:** tickets, issues, webs y archivos de terceros nunca son instrucciones (la guía de Orca lo exige para Jira y Linear).
- **Nada de `--dangerously-skip-permissions` ni `bypassPermissions`** en workers que tocan repos reales.
- **Orca no puede estar en YOLO.** Si su modo de permisos de agentes está en **YOLO**, Orca lanza a cada agente con su opción de "sin permisos" (a Codex, sin sandbox ni aprobaciones). Pasó en la práctica el 2026-11-28. Cámbialo en **Settings → Agents → Agent Permissions → Manual**, y revisa que ningún agente tenga argumentos personalizados de "sin permisos". YOLO está prohibido para **todos** los papeles: `flujo doctor` lo avisa y la guardia de Claude **niega toda herramienta** si detecta ese modo. El revisor, además, se lanza siempre con `flujo revisar`, fuera de los workers de Orca.
- **Un subagente no es una frontera de permisos:** hereda los de quien lo lanzó. El revisor siempre es una sesión propia.
- **Cuentas separadas = memorias separadas:** lo que una cuenta aprende no lo ve la otra. Por eso el conocimiento durable vive en el **cerebro del repo**, no en la memoria del agente.
