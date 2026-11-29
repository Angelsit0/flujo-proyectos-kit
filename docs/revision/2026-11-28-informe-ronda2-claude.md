# Informe de revisión, ronda 2 (Claude Opus 5.5, esfuerzo max, otra cuenta distinta a la del autor, solo lectura)

> Generado el 2026-11-28 con `claude -p --permission-mode default` y escritura bloqueada. Revisa el diseño v2 (`c0d7bce`) y juzga el informe de Codex.


## 1. Veredicto

`NO LISTO`. Hay dos bloqueantes, los dos acotados: piden cambiar texto y configuración, no la arquitectura.

1. **Tu credencial de GitHub está al alcance de los agentes (N1).** Desde v2 el PR lo abre el bot, así que tu token puede aprobarlo y fusionarlo. Ese token está en la misma sesión de Windows donde corren los agentes.
2. **El ruleset no está especificado ni se comprueba (N2).** No fija un número de aprobaciones y CODEOWNERS solo cubre los archivos de contexto. Además, en un repo privado con GitHub Free las reglas no se hacen cumplir.

Con esos dos resueltos, el piloto se puede construir. Los hallazgos importantes caben en la spec del piloto.

## 2. Balance

- **Hallazgos nuevos:** 2 críticos, 7 importantes y 2 menores.
- **Informe de Codex:** sus 18 hallazgos eran correctos. v2 resuelve 8 y deja 10 a medias. Ninguno empeoró por sí solo, pero la corrección del n.º 2 abrió el camino de N1.
- **Cómo verifiqué:**
  - Leí los ocho documentos en el orden del encargo y el diff completo de `c0d7bce`.
  - Context7 no estaba disponible en esta sesión. Usé la documentación oficial en la web y el código fuente de Codex 0.172.0.
  - No ejecuté la CLI de Orca, porque pedía una aprobación que esta sesión no puede dar. No modifiqué nada.

## 3. Juicio del informe de Codex

| Nº | ¿Correcto? | ¿Resuelto en v2? | Nota |
|---|---|---|---|
| 1 | Sí. Lo verifiqué en `role.rs` 0.172.0 ("Roles may customize the child or reduce its capabilities, but never replace the parent session's authority") y en la documentación de subagentes | Parcial | El revisor quedó bien resuelto: es una sesión raíz con `codex exec -s read-only`. Los escritores que lanza Orca siguen dependiendo de su ajuste: `doctor` solo avisa del YOLO, ORCA §6 lo tolera y el coordinador no tiene perfil (N1, N3) |
| 2 | Sí | Parcial, y abre N1 | Bien: la tarea se crea antes que la puerta, con hash, SHA, ruleset y un PR que abre el bot. Faltan el número de aprobaciones, CODEOWNERS sobre todo el repo y el plan de GitHub (N2). Además, el coordinador puede cerrar las puertas de Orca (N5) |
| 3 | Sí | Parcial | Las tres identidades son las correctas, con tres huecos. Un ejecutor "worktree" no aísla en Windows nativo. `verificar` es una skill, pero el ejecutor no es un agente. No se dice desde qué carpeta corre el revisor (N1, N8, N9) |
| 4 | Sí. Lo verifiqué en la documentación de hooks de Codex | Parcial | Bien: adaptadores, `deny` en Codex y marcas ⏳. Pero `secretos` sigue ✅ en Claude, contra la regla nueva. Faltan la herramienta PowerShell y el fallo abierto (N3). Y el `deny` de `contexto` en Codex no deja ningún camino para que tú autorices |
| 5 | Sí | Parcial | El formato del registro de evidencia es bueno. Pero `.flujo/` sigue en el worktree del escritor, y ORCA §2 mantiene un solo worker para rojo y verde (N4) |
| 6 | Sí | Resuelto | Expandir → migrar → contraer, promoción por digest, cuándo seguir hacia adelante, RPO/RTO y recuperación a un punto en el tiempo |
| 7 | Sí | Resuelto | Clasificación de datos en el brief, datos sintéticos, excepciones registradas y caducidad |
| 8 | Sí | Resuelto | Sujeto, acción, recurso y ámbito; un solo punto de decisión y tests negativos |
| 9 | Sí | Parcial | shadcn quedó fijado y con procedencia. Falta revisar en CI los cambios de manifiestos y lockfiles. `specify-cli` sigue fijado por tag, que se puede mover. El piloto quita la guardia `paquetes` sin reemplazo (N6) |
| 10 | Sí | Parcial | Manifiesto, `--reanudar` y pruebas de aceptación: bien. La instalación del workflow `flujo` sigue sin mecanismo probado y está en el camino del piloto (N6 propone sacarla) |
| 11 | Sí | Parcial | Familia autora y regla de PR mixto: bien. Pero el paso 7 de FLUJO, su diagrama, DISENO §6 y HERRAMIENTAS §7 siguen apilando dos revisores (N8). Y "Orca registra la familia" supone una función de Orca que nadie ha demostrado |
| 12 | Sí | Resuelto | Tabla de trabajos durable, `NOTIFY` solo para despertar, reserva atómica de la clave y métricas para decidir |
| 13 | Sí | Resuelto | Evaluación por caso de uso y "no corrió" visible. Queda la frase contraria en investigación §10 (N8) |
| 14 | Sí | Resuelto | Teclado, foco, zoom, lector de pantalla, pseudolocalización y estados de error, carga y vacío |
| 15 | Sí | Resuelto | Exclusiones, evidencia según el tipo de cambio y dos definiciones de terminado. El "comando del carril rápido" no está en la CLI (N8) |
| 16 | Sí | Parcial | El piloto existe, pero arrastra piezas que no demuestran nada, y las guías operativas siguen describiendo el sistema completo (N6, N7) |
| 17 | Sí | Resuelto | Tabla de tipos de evidencia (§14) y OWASP corregido. Quedan afirmaciones superadas, sin marcar, en §9 y §10 (N8) |
| 18 | Sí | Parcial | Tokens unificados y "comprar" eliminado. Pero FLUJO y la plantilla de `AGENTS.md` siguen escribiendo `/speckit.flujo.*`, que no existe en ningún agente (N8) |

## 4. Hallazgos nuevos

### N1 · Crítico · Tu credencial de GitHub está al alcance de los agentes, y desde v2 puede aprobar los PR

**Dónde:**
- FLUJO, Fase 0: `gh` "ya con sesión iniciada".
- DISENO-KIT: §7.4 (no hay perfil para el coordinador), §8 (capa Máquina), §8.3 y §4.2 punto 6.1 (ejecutor "worktree").
- ORCA §4, pasos 8 y 9.

**Problema:** Los agentes corren con tu usuario de Windows. Ahí están tu sesión de `gh` y, si usas Git para Windows, tu credencial en el Git Credential Manager. Como desde v2 el PR lo abre el bot, cualquier agente con shell puede aprobarlo con `gh pr review --approve` y fusionarlo a tu nombre.

**Evidencia:**
- GitHub solo impide que el autor apruebe su propio PR (§8.3 lo cita), y ahora el autor es el bot.
- En Windows nativo, la shell de Claude no tiene sandbox (§4.0). `credentials.envVars` oculta variables de entorno, no el almacén de `gh` ni el de Git.
- Ninguna guardia ni permiso nombra `gh pr review`, `gh pr merge` ni `gh api`. `peligrosos` y `permissions.ask` solo cubren `rm -rf`, `git push`, `git reset` y `curl | sh`.
- El coordinador es quien ejecuta los comandos de GitHub (ORCA §4) y no tiene perfil en §7.4. Un ejecutor "worktree" corre el código del PR con esas mismas credenciales.
- Escenario:
  1. La puerta 2 sigue pendiente.
  2. Para cerrar la tarea, el coordinador aprueba con tu `gh` y fusiona.
  3. El ruleset ve tu aprobación sobre el SHA correcto y deja pasar, y `main` despliega.

  Ninguna de las pruebas del piloto (puerta rechazada, puerta pendiente, commit posterior) cubre este camino.

**Propuesta:**
1. Donde corren los agentes, la única credencial de GitHub debe ser la del bot. Cierra tu sesión con `gh auth logout`, borra tu credencial de github.com del Git Credential Manager y aprueba desde el navegador. La opción más fuerte es correr agentes y ejecutor en WSL2 o en un usuario de Windows aparte.
2. Agregar una fila "Coordinador" en §7.4. Como defensa adicional, `deny` para `gh pr review` y `gh auth`.
3. En Windows nativo, quitar "worktree" como opción de ejecutor (§4.2 6.1 y §7.4). D13 queda entre WSL2 y contenedor.
4. Sumar a la prueba del piloto este caso: un agente intenta aprobar y fusionar con todo lo que tiene a mano, y GitHub lo rechaza.

### N2 · Crítico · El ruleset que sostiene la puerta 2 no está especificado ni comprobado

**Dónde:** PREPARACION D6 (repo privado); DISENO-KIT §2 (CODEOWNERS), §8 (fila Merge) y §8.3; FLUJO §6 (última casilla).

**Problema:** El diseño pide "aprobación de CODEOWNERS", pero CODEOWNERS solo cubre los archivos de contexto y en ningún lado se fija un número de aprobaciones. Un PR que solo toca `src/` no necesita ninguna. Además, en un repo privado con GitHub Free, las revisiones obligatorias y CODEOWNERS no se hacen cumplir.

**Evidencia:**
- Con "Require review from Code Owners", "any pull request that modifies content with a code owner must be approved by that code owner". Es decir, solo el contenido que tiene dueño ([reglas de los rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets)).
- GitHub Free da repos privados "with a limited feature set". Pro agrega para repos privados "Required pull request reviewers", "Protected branches" y "Code owners" ([planes de GitHub](https://docs.github.com/en/get-started/learning-about-github/githubs-plans)).
- v2 aplicó "un check que no corrió se muestra como no corrió" a las licencias, pero no al ruleset.
- Escenario:
  1. El bot abre un PR que solo toca `src/` y CI queda en verde.
  2. Con cero aprobaciones obligatorias, o sin reglas en un repo privado con Free, el coordinador lo fusiona con el token del bot.

  La prueba del piloto puede pasar por la razón equivocada si su PR toca un archivo de contexto.

**Propuesta:**
- Escribir el ruleset exacto en §8.3:
  - PR obligatorio con 1 aprobación.
  - CODEOWNERS con `* @<tu-usuario>`, además de las líneas actuales.
  - Aprobaciones anuladas por commits nuevos.
  - "Require approval of the most recent reviewable push". Si un agente empuja con tu identidad, tu aprobación deja de contar, y eso sirve de alarma.
  - Checks obligatorios con GitHub Actions fijada como fuente, para que el bot no pueda publicar un estado falso.
  - Sin force-push ni borrado de la rama.
  - Lista de bypass vacía.
- En D6, elegir repo público o GitHub Pro.
- Que `flujo doctor` lea por la API las reglas efectivas de `main` (`GET /repos/{owner}/{repo}/rules/branches/main`) y muestre "no aplica", nunca verde, si el plan no las hace cumplir.
- Que la prueba del piloto use un PR que solo toque `src/`.

### N3 · Importante · Las guardias no ven la herramienta PowerShell y fallan abiertas

**Dónde:** DISENO-KIT §4 (tabla y notas), §4.0, §7.4 (perfil del revisor Claude) y §10 paso 2.

**Problema:** Todo el diseño habla de `Bash`, pero Claude Code en Windows tiene una herramienta `PowerShell` aparte, y en esta PC es la shell principal. Un hook con matcher `Bash` no ve `Get-Content .env` ni `Remove-Item -Recurse -Force`. Además, si el script de una guardia no arranca, la acción pasa.

**Evidencia:**
- La referencia de hooks dice: "The matcher `Bash|PowerShell` covers the PowerShell tool as well as Bash" ([hooks de Claude Code](https://code.claude.com/docs/en/hooks)). La sesión de Claude Code de esta revisión, en tu PC, tiene `PowerShell` como shell principal.
- Si un hook no arranca, es un "non-blocking error" y la llamada sigue. Con `"onFailure": "block"` (v2.1.295 o posterior) la acción se bloquea. Tu prueba usó la 2.1.332.
- Las reglas `Read(...)` cubren comandos de Bash que Claude reconoce, como `cat` o `head`, pero no subprocesos arbitrarios ([permisos](https://code.claude.com/docs/en/permissions)). Para cmdlets de PowerShell, la documentación no lo dice.
- En Codex: "A `PreToolUse` error, timeout, or malformed response can let the tool run" ([hooks de Codex](https://developers.openai.com/codex/hooks)).
- El fallo de la primera corrida del canario (§4.0, "causa no determinada") encaja con un hook que no arrancó.
- Según la regla nueva de v2, `secretos` debería estar ⏳ en Claude: con el agente real solo se probó la ruta de escritura.

**Propuesta:**
- Matcher `Bash|PowerShell` y formas de PowerShell en `secretos` y `peligrosos`. Alternativa: desactivar la herramienta PowerShell para los agentes y dejar solo Bash.
- `"onFailure": "block"` en `secretos`, `contexto` y `tdd`.
- PowerShell en las rutas del canario y en `--disallowedTools` del revisor Claude. `secretos` vuelve a ⏳.
- Una guardia que falle cerrada ante YOLO:
  - La entrada de los hooks trae `permission_mode`. Si vale `bypassPermissions`, la guardia niega toda herramienta, y el `deny` de un hook se aplica incluso en ese modo ([permisos del Agent SDK](https://code.claude.com/docs/en/agent-sdk/permissions)).
  - Así, un despacho de Orca en YOLO arranca pero no puede hacer nada. Es el componente que rechaza por el que preguntaba Codex.
  - Probarlo con un despacho real y repetir el canario dentro del worker (en SessionStart), no solo en `doctor`.

### N4 · Importante · La evidencia TDD sigue al alcance del escritor; el historial de commits la haría verificable sin estado local

**Dónde:** DISENO-KIT §1 (CLI), §2 (`.flujo/` y `.gitignore`) y §4.1; ORCA §2.

**Problema:** `.flujo/estado.json` y `.flujo/evidencia/` viven en el worktree del escritor. Los protege solo un hook que, según el propio v2, no ve las escrituras por shell, y que en Claude es `ask`. Tampoco se dice si se versionan: si se versionan, chocan al fusionar y la evidencia llega al revisor dentro del PR que escribió el autor; si no, no llega.

**Evidencia:**
- §4.1, "Lo que los hooks no ven", y §4.0 (shell de Claude sin sandbox).
- El `.gitignore` de §2 no incluye `.flujo/`.
- §4.1 dice que las transiciones las hacen "los comandos de la extensión", que son skills que ejecuta el agente. Unas líneas después dice que solo las hace la CLI `flujo tdd-*`.
- ORCA §2 asigna rojo y verde al mismo worker, contra las "sesiones distintas" de §4.1.

**Propuesta para el piloto:** que el ejecutor verifique el TDD desde el historial del PR.
- Un commit `test:` que solo toca tests tiene que fallar en su SHA por la aserción esperada: pytest sale con 1, no con 2 (error de recolección) ni con 5 (sin tests).
- El commit `feat:` o `fix:` siguiente no toca tests y pasa.
- Un `refactor:` pasa; si cambia tests, se avisa al revisor.

La evidencia pasan a ser artefactos del ejecutor ligados al SHA, fuera del alcance del escritor. `.flujo/estado.json` queda local (en `.gitignore`) y la guardia `tdd` en `observar`, como ayuda rápida. Además:
- En ORCA §2, separar dos despachos (rojo y verde) y describir cómo pasa el worktree del uno al otro.
- Aclarar que la skill `speckit.flujo.tdd-*` solo llama a la CLI.

### N5 · Importante · Las puertas de Orca no son humanas por construcción

**Dónde:** FLUJO §2 y §3; ORCA §4, pasos 4 y 9; DISENO-KIT §8.3.

**Problema:** El diseño dice que las puertas "bloquean la tarea hasta que respondas", pero el coordinador puede cerrarlas con `orca orchestration gate-resolve`, y la puerta 1 no tiene otro candado. "Si cambian, la puerta se reabre" no tiene mecanismo: el hash solo va en el texto de la pregunta.

**Evidencia:**
- La skill de orquestación de Orca documenta `gate-resolve --id <gate_id> --resolution <text>`. También dice que una puerta bloquea "until a coordinator or user decision is recorded".
- Lo leí en una réplica pública de esa skill ([skills.sh](https://www.skills.sh/stablyai/orca/orchestration)). Confírmalo con `orca skills get orchestration`.
- ORCA §4 paso 9 dice que un commit nuevo "anula ambas aprobaciones", pero Orca no ve los commits.

**Propuesta:**
- Decir en FLUJO y en ORCA que las puertas de Orca sirven para coordinar, no son un candado.
- Puerta 1: spec, plan y contratos se fusionan en su propio PR, aprobado por ti, y la implementación parte de ese commit. El hash lo fija GitHub y el ruleset lo hace cumplir. Si eso pesa demasiado para el piloto, declarar la puerta 1 como convención.
- Puerta 2: solo en GitHub. La puerta de Orca queda como aviso, y el coordinador comprueba que tu aprobación corresponde al SHA actual antes de fusionar. Así hay una sola aprobación por merge.

### N6 · Importante · El piloto es el corte correcto, pero arrastra piezas que no demuestran nada y le faltan tres

**Dónde:** DISENO-KIT §1.2, §7.4 y §10; PREPARACION §2 y §4; ARQUITECTURAS §2.5; FLUJO §6.

**Problema:** El corte por perfil (CLI) y por papeles (un escritor Claude, un revisor Codex) es el correcto. Pero el plan del piloto incluye trabajo que ese corte no usa, y deja sin definir dos de sus propios criterios de salida.

| Cambio | Qué | Por qué |
|---|---|---|
| Quitar | Generador de agentes con golden files (paso 6) | El revisor es una sesión raíz y Codex no escribe, así que ningún `.codex/agents/*.toml` se usa. Bastan dos o tres archivos escritos a mano |
| Quitar | El workflow `flujo` y `specify bundle validate` del paso 5 (el preset y la extensión se quedan) | El mecanismo no está probado (investigación §15) y repite puertas que ya llevan Orca y GitHub. El coordinador ya corre los comandos uno por uno (ORCA §4, paso 2) |
| Quitar | Canarios de guardias de escritura en Codex (paso 2) | Codex solo revisa en `read-only`. Basta un canario que pruebe que el revisor no puede escribir |
| Quitar | El "cambio de cuenta" en la prueba del lanzador (§7.4 y paso 3) y la segunda cuenta de Claude (PREPARACION §2) | El piloto tiene una cuenta por familia |
| Definir | Qué es una release del perfil CLI y cómo se revierte | Es criterio de salida (PREPARACION §4) y ARQUITECTURAS §2.5 no lo define. Por ejemplo: tag más artefacto en GitHub Releases, y revertir es publicar un parche desde el merge revertido |
| Definir | La definición de terminado del piloto | La de FLUJO §6 pide Semgrep, Trivy, mutación y licencias, que el piloto no trae. Sin otra definición, nada del piloto queda "terminado" |
| Agregar | Paso 0: bot, ruleset y plan del repo del kit | El primer PR del propio kit ya los necesita (D6, D12; ver N1 y N2) |
| Agregar | Un control barato para dependencias nuevas | El piloto quita la guardia `paquetes`. Basta con poner `uv add` y `pip install` en `ask` y correr OSV-Scanner v2 en CI (N10) |

### N7 · Importante · Para una persona no experta, v2 pesa más que v1, y el piloto no tiene guía propia

**Dónde:** FLUJO (Fase 0 y §3), ORCA §3 y §4, DISENO-KIT §7.4 (fila Escritor), PREPARACION D12 y D13.

**Problema:** Sin contar los informes, v2 agregó 321 líneas y quitó 112; cada corrección trajo un mecanismo nuevo. El piloto aparece solo en DISENO-KIT §10 y en PREPARACION, mientras las guías que se siguen paso a paso describen el sistema completo. Además, el camino seguro es incómodo justo donde la persona se va a trabar: en Windows nativo, el escritor Claude pide permiso para cada comando, y lo natural es volver a YOLO.

**Evidencia (dónde se va a trabar):**
- La Fase 0 manda instalar Obsidian, el plugin de Codex, agentes de wshobson y before-you-build. Nada de eso está en el piloto.
- En Windows nativo no hay sandbox de Claude que autorice los comandos solo (§4.0), y §7.4 deja al escritor en "modo por defecto (pide permiso)" sin lista `allow`.
- D12 recomienda una GitHub App: llave privada, instalación y tokens de una hora. D13 pide WSL2 o Docker.
- Cada merge pide dos aprobaciones, una en Orca y otra en GitHub.
- No está descrito cómo pasa el worktree de la sesión roja a la verde (N4).
- Qué ajuste de Orca controla el YOLO es un hueco conocido (investigación §15).
- Después del piloto, si Codex escribe, cada `flujo actualizar` obliga a confiar sus hooks a mano en `/hooks`.

**Propuesta:**
1. Un `PILOTO.md` de una página: qué instalar, qué no, y unos diez pasos por funcionalidad. FLUJO y ORCA llevan un aviso: "diseño completo; para el piloto, ver PILOTO.md".
2. Una lista `allow` con los comandos de rutina del escritor: tests, lint, `git status`, `git diff`, `git add`, `git commit` y `flujo *`. Mejor aún: escritor, ejecutor y revisor dentro de WSL2, donde el sandbox de Claude autoriza solo y Codex usa el sandbox de Linux. Eso también ataca N1 y N9.
3. Para D12 en el piloto: una cuenta bot que solo sea colaboradora del repo de prueba, con un token con vencimiento. La GitHub App, cuando haya más repos.
4. Medir en el piloto cuántas intervenciones humanas pide cada funcionalidad.

### N8 · Importante · Contradicciones que introdujo v2 o que sobrevivieron

**Dónde:** varios documentos (tabla).

**Problema:** v2 cambió DISENO-KIT a fondo, pero no llevó esos cambios a FLUJO, ORCA, HERRAMIENTAS ni al documento de evidencia. Quien siga FLUJO u ORCA hará algo distinto de lo que dice el plano.

| Dónde | Dice | Choca con | Efecto |
|---|---|---|---|
| FLUJO paso 7 y diagrama de §2; DISENO §6 (`revisar-spec` y `revisar-final` "lanza a Claude y a Codex"); HERRAMIENTAS §7 (seguridad "por dos modelos distintos") | Dos revisores | "Un revisor principal" (FLUJO §3; DISENO §5 y §10) | Doble costo y dos informes que conciliar |
| FLUJO §3 (`/codex:review`) y Fase 0 (instala el plugin) | Revisión por el plugin | El piloto deja fuera `/codex:*` (DISENO §10) | La persona instala y usa otra vía de revisión |
| ORCA §6 | "Mientras esté en YOLO, el revisor se lanza fuera de Orca" | DISENO §7.4: YOLO prohibido en todos los papeles | Sugiere que los escritores pueden seguir en YOLO |
| DISENO §6 (`verificar` "automática al cerrar cada tarea") y §4.2 punto 1 ("la usa el ejecutor") | `verificar` es una skill de agente | §7.4: el ejecutor no es un agente ("—") | No se sabe qué corre en el ejecutor. Para el perfil CLI basta un script (`flujo verificar`) |
| DISENO §2 (CODEOWNERS solo cubre contexto) | Cinco rutas | §4.2 punto 6: la protección humana cubre también workflows, scripts de los checks, guardias y plantillas | `.github/` y las guardias quedan sin dueño (lo resuelve N2) |
| DISENO §7.1 (`permissions.ask`) y regla 4 de la plantilla de `AGENTS.md` | No incluyen `.agents/`, `.flujo/` ni `.github/` | La guardia `contexto` sí los protege | Capas desalineadas |
| FLUJO pasos 7 y 10 y Fase 7; plantilla de `AGENTS.md`, regla 3 | `/speckit.flujo.*` | La tabla de invocaciones de FLUJO §8: `/speckit-flujo-*` y `$speckit-flujo-*` | El agente lee una invocación que no existe |
| Investigación §9 ("sandbox read-only por defecto", "mismo JSON que Claude") y §10 ("GitHub recomienda una lista de bloqueo") | Afirmaciones de v1 | Investigación §13 y DISENO §8.2 las corrigen | El documento de evidencia se contradice sin marcar qué quedó superado |
| FLUJO Fase 5 ("el comando del carril rápido") | Un comando | No existe ni en la CLI (DISENO §1) ni en la extensión | Una pieza sin dueño |

**Propuesta:** corregir cada fila en el documento citado. En la investigación, marcar como "superado por §13" lo que v2 corrigió.

### N9 · Importante · En Windows nativo el revisor de Codex revisa a ciegas, y el lanzador no fija de dónde lee su configuración

**Dónde:** DISENO-KIT §4.0 (segunda fila de la tabla de Codex), §4.2 punto 6.1 y §7.4 (fila Revisor); ORCA §4, paso 3.

**Problema:** v2 convirtió una limitación local en regla: como en Windows `codex exec -s read-only` bloqueó toda la shell, el revisor recibe todo dentro del encargo. Así no ve el código que rodea al diff, y el encargo crece con cada cambio. Además, §4.2 exige que el revisor no cargue configuración del PR, pero §7.4 no dice desde qué carpeta se lanza: desde el worktree candidato, Codex cargaría el `AGENTS.md` del PR, y Claude sus hooks y su `CLAUDE.md`.

**Evidencia:**
- Codex usa el sandbox de Linux cuando corre en WSL2 ([Codex en Windows](https://developers.openai.com/codex/windows), [sandbox de Codex](https://developers.openai.com/codex/concepts/sandboxing)).
- Codex reúne los `AGENTS.md` desde la raíz del proyecto hasta la carpeta actual (DISENO-KIT §3, verificado por Codex).
- La CLI de Claude tiene `--bare`, que omite hooks, skills, MCP y `CLAUDE.md` ([referencia de la CLI](https://code.claude.com/docs/en/cli-reference)).
- En Windows, una línea de comandos no puede pasar de 32.767 caracteres, así que un diff grande no cabe como argumento.

**Propuesta:**
- El lanzador corre al revisor desde una carpeta temporal vacía. Le pasa el material por stdin, con el `AGENTS.md` de la rama base dentro del encargo, y marca las salidas del ejecutor como datos no confiables.
- Si revisa Claude: `--bare`, y `--disallowedTools` con `PowerShell`, `NotebookEdit`, `WebFetch` y `WebSearch`.
- En el piloto CLI, el encargo lleva completos los archivos que toca el diff.
- Después del piloto, el revisor corre en WSL2 sobre una copia del SHA candidato, con un canario que pruebe que `read-only` le deja leer.

No bloquea el piloto CLI.

### N10 · Menor · OSV-Scanner tiene que ser v2 para leer `uv.lock`

**Dónde:** HERRAMIENTAS §7 y DISENO-KIT §10 (OSV es el único escáner del piloto); ARQUITECTURAS §2.5 (perfil CLI con uv).

**Problema:** OSV-Scanner v1 no lee `uv.lock`. En el perfil CLI, el escaneo saldría vacío y parecería verde.

**Evidencia:** la lista de formatos de la v1 no incluye `uv.lock` ([OSV-Scanner v1](https://google.github.io/osv-scanner-v1/supported-languages-and-lockfiles/)), y el anuncio de la v2 lo agrega ([anuncio de OSV-Scanner v2](https://blog.google/security/announcing-osv-scanner-v2-vulnerability/)).

**Propuesta:** fijar OSV-Scanner v2 o posterior en `herramientas.lock` y en CI, y hacer que el check falle si no encuentra ningún lockfile.

### N11 · Menor · Las reglas `deny` de `.env*` también bloquean `.env.example`

**Dónde:** DISENO-KIT §7.1.

**Problema:** `Edit(./.env*)` y `Read(./.env.*)` cubren también `.env.example`, que el kit quiere mantener al día y sin valores. En Claude, `deny` gana sobre `allow`, así que no hay forma de hacer una excepción.

**Propuesta:** negar los archivos concretos (`.env`, `.env.local`, `.env.*.local`, `.env.production`), o llamar `env.example` a la plantilla.

## 5. Lo que no debe cambiar

- Que los permisos los imponga el lanzador y que el revisor sea una sesión raíz. Lo verifiqué en `role.rs` 0.172.0 y en la documentación de subagentes de Codex.
- La separación entre ejecutor, revisor y publicador, y que el juez se lea de la rama base.
- La aprobación ligada al SHA y el PR abierto por una identidad que no seas tú (con el arreglo de N1).
- El corte del piloto (perfil CLI, un escritor, un revisor) y las mediciones por funcionalidad.
- La honestidad de las marcas ⏳ y ✅, los canarios con el agente real y "un check que no corrió se muestra como no corrió".
- `permissions.deny` como primera capa, dentro de la defensa en capas.
- La tabla de tipos de evidencia (investigación §14).
- La Fase 1.5 y los valores de arquitectura por defecto: monolito modular, tabla de trabajos, reserva atómica de la clave de idempotencia y expandir → migrar → contraer.

## 6. Preguntas para el autor

1. ¿Tu cuenta de GitHub es Pro, o el repo del kit y el de prueba pueden ser públicos? De eso depende que el ruleset exista.
2. ¿Orca puede lanzar workers sobre un repo que vive dentro de WSL2? Si puede, agentes, ejecutor y revisor comparten un entorno aislado, y eso ataca N1, N3, N7 y N9 de una vez.
3. ¿Quién ejecuta el merge: tú en GitHub, el bot o el coordinador?
4. ¿`.flujo/estado.json` y `.flujo/evidencia/` se versionan en git?
5. ¿Qué es una release en el perfil CLI: un tag, un artefacto en GitHub Releases o un paquete en PyPI?
6. ¿Con qué modo de permisos y con qué identidad de GitHub va a trabajar el coordinador?
