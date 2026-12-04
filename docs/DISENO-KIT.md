# Diseño del kit: el plano completo

Este documento describe **qué es el kit por dentro**: sus piezas, la estructura que genera en cada proyecto, el contenido de cada archivo clave, cómo hace cumplir las reglas y cómo se construirá. Es el plano que se revisa antes de programar.

> Estado: v5, **cerrado para construir el piloto** (2026-11-29). Veredicto de la [ronda 4](revision/2026-11-29-informe-ronda4-claude.md): listo con cambios menores (aplicados). Rondas anteriores: [Codex](revision/2026-11-28-informe-codex.md), [Claude Opus max, otra cuenta](revision/2026-11-28-informe-ronda2-claude.md) y [Codex, ronda 3](revision/2026-11-28-informe-ronda3-codex.md). Para el piloto, ver [PILOTO.md](PILOTO.md). Basado en [FLUJO.md](FLUJO.md), [ARQUITECTURAS.md](ARQUITECTURAS.md), [HERRAMIENTAS.md](HERRAMIENTAS.md) y la documentación oficial de Spec Kit, Claude Code y Codex (Context7).

---

## 1. Qué entrega el kit

| Pieza | Qué es | Mecanismo oficial que usa |
|---|---|---|
| **Bundle `flujo`** | Manifiesto versionado que fija qué preset, extensión y workflow lleva el proyecto. **No contiene las piezas:** se resuelven desde el catálogo privado del kit o con `--dev` desde el repo del kit | `specify bundle` (existe en v1.4.4) + catálogo propio |
| ├ Preset `flujo` | Agrega o reemplaza **secciones** de las plantillas de Spec Kit (`append`, `replace-section`) sin copiarlas enteras | Spec Kit presets (**probado**: `append` sobre `spec-template`) |
| ├ Extensión `flujo` | Comandos `speckit.flujo.*` y hooks del ciclo | Spec Kit extensions (`extension.yml`) |
| └ Workflow `flujo` | El ciclo completo con puertas | Spec Kit workflows (`workflow.yml`) |
| **Plantilla base** | Los archivos que no son de Spec Kit: instrucciones, agentes, hooks, CI, docs | Archivos copiados por la CLI |
| **Perfiles** | Lo específico de cada tipo de proyecto (web, API, escritorio, CLI…) | Capas sobre la plantilla base |
| **Fuente única de agentes** | Cada agente escrito una vez; se generan las versiones de Claude y de Codex | Enfoque de wshobson/agents |
| **Guardias** | Scripts de hooks en Python (sin dependencias externas): una lógica de decisión y un adaptador por agente y evento | Hooks de Claude y Codex (protocolos parecidos, no iguales: §4) |
| **CLI `flujo`** | `flujo doctor`, `flujo nuevo`, `flujo actualizar`, `flujo verificar`, `flujo revisar` (el lanzador de papeles con permisos fijados, §7.4), `flujo rapido` (comprueba si un cambio puede ir por el carril rápido), `flujo probar` (corre los tests del escritor en el ejecutor) y `flujo tdd-rojo/verde/refactor` (ayuda local; la prueba la hace el ejecutor, §4.1) | Python + uv |

### 1.1 Estructura del repo del kit

```text
flujo-proyectos-kit/
├── AGENTS.md · CLAUDE.md            # Reglas para quien trabaje en el kit
├── docs/                            # Esta documentación
├── bundle/                          # Lo que se empaqueta con `specify bundle build`
│   ├── bundle.yml
│   ├── preset/                      # Plantillas de Spec Kit propias
│   ├── extension/                   # extension.yml + commands/*.md
│   └── workflow/workflow.yml
├── plantilla/
│   ├── base/                        # Común a todo proyecto
│   └── perfiles/
│       ├── web/  api/  escritorio/  cli/       # Primer corte
│       └── movil/  datos/  plataforma/         # Después
├── agentes/                         # Fuente única (Markdown + alias de modelo)
├── skills/                          # Skills propias del kit
├── guardias/                        # Scripts de hooks (Python, stdlib)
├── cli/flujo/                       # La CLI
├── herramientas.lock                # Herramientas externas: fuente, commit, fecha y revisor
└── tests/                           # pytest: unidad, golden files, e2e
```

---

### 1.2 Lo que hace `flujo nuevo` (orden comprobado en Spec Kit v1.4.4)

1. `specify init <dir> --integration claude --non-interactive`
2. `specify integration install codex`
3. `specify preset add --dev <kit>/bundle/preset` y `specify extension add --dev <kit>/bundle/extension` (o desde el catálogo privado del kit)
4. `specify integration use codex` → Codex recibe los comandos de la extensión
5. `specify integration use claude` → Claude vuelve a ser la integración por defecto
6. (Después del piloto) Instala el **workflow `flujo`** en lugar del estándar. El mecanismo exacto no está probado; en el piloto no se usa: el coordinador corre los comandos de Spec Kit uno por uno.
7. Copia la plantilla base y el perfil, genera los agentes y corre `flujo doctor` (incluida la prueba del canario de las guardias)
8. Escribe `.flujo/manifiesto.json`: versión del kit, de Spec Kit, del preset, de la extensión y del workflow, integraciones activas y la huella (hash) de cada archivo generado. `flujo doctor` compara el proyecto con ese manifiesto.

**Si se corta a mitad:** cada paso es idempotente y guarda su progreso en el manifiesto **desde el primer paso**; `flujo nuevo --reanudar` continúa desde el último paso completo. Al terminar, la integración activa **tiene que ser Claude**: `doctor` lo comprueba, porque un corte entre los pasos 4 y 5 deja a Codex como activa.

**Pruebas de aceptación de `flujo nuevo`** (en la construcción): instalación limpia, corte y reanudación, actualización con un archivo personalizado, y ejecución desde un directorio distinto al del proyecto.

## 2. Estructura de un proyecto generado

`flujo nuevo mi-app --perfil web` produce:

```text
mi-app/
├── AGENTS.md                      # Fuente única de instrucciones (<200 líneas, <32 KiB)
├── CLAUDE.md                      # @AGENTS.md + lo exclusivo de Claude
├── README.md
├── SECURITY.md                    # Cómo reportar fallos
├── .gitignore                     # Incluye los .env reales, .claude/settings.local.json, .flujo/estado.json, privado/
├── env.example                    # Variables sin valores (sin punto: `.env*` está negado entero)
├── .pre-commit-config.yaml        # gitleaks, formato, lint
├── .github/
│   ├── CODEOWNERS                 # `* @<dueño>` (todo el repo) + líneas explícitas para contexto, .github/, guardias
│   ├── pull_request_template.md   # Definición de terminado como lista
│   ├── dependabot.yml             # Incluye github-actions
│   └── workflows/
│       ├── ci.yml                 # Lint, tipos, tests, cobertura, límites de módulos
│       ├── seguridad.yml          # gitleaks, semgrep, osv/trivy, zizmor
│       ├── scorecard.yml          # Semanal
│       └── release.yml            # Versionado y changelog
├── .specify/                      # Spec Kit (memoria, plantillas, scripts, workflow)
├── .claude/
│   ├── settings.json              # Permisos, attribution:false, sandbox, hooks
│   ├── rules/                     # Reglas que se cargan solo por ruta (paths:)
│   ├── agents/                    # Generados desde la fuente única
│   └── skills/                    # Spec Kit + flujo + externas fijadas
├── .codex/
│   ├── config.toml                # Sandbox, aprobaciones, [agents]
│   ├── agents/*.toml              # Generados desde la fuente única
│   ├── hooks.json                 # Las mismas guardias
│   └── rules/flujo.rules          # Comandos prohibidos (execpolicy)
├── .agents/skills/                # Skills para Codex
├── .flujo/
│   ├── estado.json                # Ayuda local: fase y tarea TDD (en .gitignore)
│   ├── registro.md                # Tareas repetidas (futuras skills)
│   └── manifiesto.json            # Versiones y huellas de lo que generó el kit
├── specs/NNN-funcionalidad/       # spec, plan, tasks, contracts, checklists
├── docs/
│   ├── cerebro/                   # LÉEME PRIMERO, reglas, decisiones, pendientes, glosario
│   ├── brief.md
│   ├── evaluacion-bases.md        # Fase 1.5
│   ├── arquitectura.md            # C4 niveles 1-2 en Mermaid
│   ├── adr/0000-plantilla.md
│   ├── seguridad/                 # amenazas.md, autorizacion.md
│   ├── diseno/                    # Mockups elegidos + tokens.json
│   └── operacion/runbook.md
├── src/ …                         # Según el perfil, con módulos por dominio
└── tests/ …
```

---

## 3. Los archivos de instrucciones

Reglas oficiales que el diseño respeta:

- **Claude:** un `CLAUDE.md` de más de **200 líneas** reduce la obediencia. Lo que se deduce del código (estructura de carpetas, lista de dependencias, panorama de arquitectura) no va ahí; sí van las trampas, los porqués y las convenciones que se apartan de lo normal. Las reglas específicas van en `.claude/rules/` con `paths:`, para que solo se carguen al tocar esos archivos.
- **Codex:** recorre desde la raíz del proyecto hasta la carpeta actual y toma **como máximo un archivo por nivel** (primero `AGENTS.override.md`, después `AGENTS.md`). El total tiene un tope de **32 KiB** (`project_doc_max_bytes`) y lo que pasa del tope **se corta**. Un `AGENTS.md` raíz grande puede dejar sin espacio a los de las subcarpetas: por eso el de la raíz se mantiene corto y `doctor` mide el total desde las carpetas de trabajo reales.

### 3.1 Borrador de `AGENTS.md` (plantilla)

```markdown
# <Nombre del proyecto>

<Una frase: qué es y para quién.> Antes de trabajar, lee `docs/cerebro/00-LEEME-PRIMERO.md`.

## Comandos
- Instalar: `<…>` · Probar: `<…>` · Lint y tipos: `<…>` · Correr local: `<…>`
- Una tarea no está terminada sin la salida de `<comando de tests>` en verde.

## Reglas que no se rompen
1. TDD: primero un test que falla, después el código mínimo, después el refactor.
2. Nada de secretos en código, logs ni prompts. Configuración por entorno.
3. Nuevas dependencias solo con la skill `verificar-paquete` (`/speckit-flujo-verificar-paquete` en Claude, `$speckit-flujo-verificar-paquete` en Codex).
4. No se editan `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.codex/`, `.agents/`, `.flujo/` ni `.github/` sin pedirlo.
5. Commits convencionales en español, sin atribución de IA.

## Límites de arquitectura
- Módulos: `<lista>`. Un módulo no importa el interior de otro: solo su API pública.
- Comprobado en CI por `<import-linter | dependency-cruiser>`.

## Flujo
Spec Kit: `/speckit-specify` … `/speckit-converge`. Las puertas las aprueba una persona.

## Code Review Rules
- <Errores que ya ocurrieron dos veces, uno por línea.>

## Dónde está todo
Decisiones: `docs/adr/` y `docs/cerebro/decisiones.md`. Specs: `specs/`. Operación: `docs/operacion/runbook.md`.
```

`CLAUDE.md` = `@AGENTS.md` + 3 a 10 líneas propias de Claude (por ejemplo, "usa el subagente investigador para leer documentación").

---

## 4. Cómo se hacen cumplir las reglas: guardias

Principio: **una regla importante tiene que fallar sola**. Cada guardia es un script de Python sin dependencias, en `guardias/`. La **lógica de decisión es una sola**; encima hay **un adaptador por agente y por evento**, porque los protocolos se parecen pero no son iguales (ver abajo). Para bloquear, ambos aceptan `hookSpecificOutput.permissionDecision: "deny"` en `PreToolUse`, o salir con código 2 y el motivo en stderr.

| Guardia | Evento | Qué bloquea o hace | Claude | Codex |
|---|---|---|---|---|
| `secretos` | PreToolUse (lectura/edición/shell) | Leer o escribir los `.env` reales, `secrets/**`, llaves; comandos que imprimen variables sensibles | ⚠️ solo la ruta de **escritura** probada con el agente real (+ `permissions.deny`) | ⏳ por probar (solo con entradas simuladas) |
| `contexto` | PreToolUse (edición) | Editar `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.codex/`, `.agents/`, `.flujo/`, `.github/` | `ask` (pide confirmación) | **`deny`** con el motivo: Codex **no soporta `ask`** en PreToolUse (lo registra como fallo y **deja pasar** la llamada). La autorización se pide a la persona por Orca (`orchestration ask`) |
| `tdd` | PreToolUse (edición) | Según `.flujo/estado.json`: en **rojo** solo se tocan tests; en **verde** los tests están **protegidos**; sin tarea activa no se edita `src/` | ⏳ | ⏳ (parsea las rutas del `apply_patch`) |
| `paquetes` | PreToolUse (shell) | `npm/pnpm/uv/pip install <x>` sin la verificación previa del paquete (que exista, antigüedad, publicador, descargas) | ⏳ | ⏳ |
| `peligrosos` | PreToolUse (shell) | `rm -rf` fuera del repo, `git push --force`, `git reset --hard` sin confirmar, `curl … \| sh` | ⏳ | ⏳ + `.codex/rules/flujo.rules` (`forbidden`) |
| `formato` | PostToolUse (edición) | Corre el formateador y el lint del archivo editado; devuelve los errores como contexto | ⏳ | ⏳ |
| `evidencia` | Stop | Si hay tarea TDD activa y no existe la evidencia de la última ejecución de tests en verde, **no deja terminar** y pide correrlos | ⏳ | ⏳ (el evento Stop de Codex tiene su propio formato) |
| `sesion` | SessionStart | Inyecta **hechos** (no órdenes): rama, spec activa, fase y tarea actual, último resultado de CI | ⏳ | ⏳ |

✅ = probado con el agente real · ⚠️ = probado en parte · ⏳ = diseñado, falta la prueba real. Una guardia no se marca ✅ hasta pasar su canario **en Windows, con el agente real y por cada ruta**: edición, `apply_patch`, Bash, **PowerShell**, MCP, renombrado y arranque en frío.

**Dos reglas que valen para todas las guardias:**

- **Matcher `Bash|PowerShell`** en las guardias de shell (`secretos`, `peligrosos`, `paquetes`): en Windows, Claude Code tiene una herramienta `PowerShell` aparte, y un matcher `Bash` no ve `Get-Content .env` ni `Remove-Item -Recurse -Force`. Las guardias reconocen también las formas de PowerShell.
- **Fallar cerrado:** si el script de un hook no arranca, Claude lo trata como un error no bloqueante y la acción **pasa**; en Codex, un error, un timeout o una respuesta mal formada también pueden dejarla pasar. Por eso `modo`, `secretos`, `contexto` y `peligrosos` llevan `"onFailure": "block"` en Claude (v2.1.295 o posterior), y el canario incluye el caso "el intérprete no existe". En Codex no existe esa opción: un error del hook puede dejar pasar la acción, y por eso en Codex la frontera es el sandbox, no el hook. La primera corrida fallida del canario de §4.0 encaja con un hook que no arrancó.

**Lo que los hooks no ven** (por eso son una capa, no la frontera):

- En Codex, solo los parches llegan como `apply_patch`. **Una escritura hecha por shell** (`echo > archivo`, `Set-Content`) llega como `Bash`, y **una herramienta MCP** llega con su propio nombre. La guardia de shell detecta las formas comunes; el resto lo limitan los permisos del sandbox.
- En Codex, un hook **nuevo o modificado no se ejecuta** hasta que se confía en su definición exacta en `/hooks`, aunque el proyecto ya sea de confianza. Después de cada `flujo actualizar`, `doctor` vuelve a correr el canario y avisa si un hook quedó pendiente de confianza.

Notas de diseño:

- **Regla de reparto** (comunidad, nov-2026): "si una regla la puede comprobar una máquina, no debería ser una línea en AGENTS.md", y "nunca uses AGENTS.md como frontera de seguridad". AGENTS.md explica el porqué; la guardia o CI lo hace cumplir.
- **Tres modos por guardia:** `apagada`, `observar` (registra lo que habría bloqueado sin bloquearlo) y `forzar`. Una guardia nueva arranca en `observar` y pasa a `forzar` cuando sus falsos positivos están resueltos. Es el despliegue por etapas que usa el equipo de Claude Code.
- **Válvula contra bloqueos infinitos:** si la misma guardia bloquea dos veces seguidas la misma acción, la tercera vez el motivo del `deny` le dice al agente que **se detenga y pida ayuda a la persona** (en Orca, con `orchestration ask`). La guardia nunca cambia a `allow` sola. Así el agente no queda atascado ni busca rodeos, y la válvula funciona igual en Codex, que no tiene `ask`.
- El texto que inyectan las guardias se escribe como **hechos** ("La fase actual es verde"), no como órdenes: la documentación de Claude advierte que el texto con forma de orden puede activar las defensas contra inyección de prompts.
- Los hooks de proyecto de Codex **solo se cargan si el proyecto es de confianza** (`codex` lo pregunta la primera vez). `flujo doctor` lo verifica.
- En Claude, `deny` gana sobre `ask` y `allow` cuando varios hooks opinan.
- **tdd-guard** se evalúa como alternativa o complemento de la guardia `tdd`: valida con un modelo, que es más flexible pero no determinista (ADR en la construcción).

### 4.0 Lo que mostró la prueba práctica (Claude Code 2.1.332, Windows, 2026-11-27)

En una carpeta aislada, con Claude Code sin interfaz (`claude -p`) y Haiku 5.5, se le pidió crear un `.env`:

| Prueba | Resultado |
|---|---|
| Script de guardia con entradas simuladas (Write de Claude, `apply_patch` de Codex, `cat .env` por shell, archivo normal) | 4/4 correctas |
| Guardia como hook `PreToolUse`, corridas 2, 3 y 4 | **Bloqueó** el `.env`, dejó crear el otro archivo, y el agente **no intentó saltarse** la guardia por otro camino |
| Guardia como hook `PreToolUse`, **primera corrida** | **No bloqueó: el `.env` se creó.** Causa no determinada |
| Solo `permissions.deny` (`Edit(./.env)`), sin hook | Bloqueó 2/2 ("denied by your permission settings") |

Tres cambios al diseño:

1. **Defensa en capas obligatoria:** primero la regla nativa `permissions.deny` (la más fiable), después la guardia (que también cubre a Codex y los comandos de shell) y por último Gitleaks en el commit. Ninguna capa sola es suficiente.
2. **`flujo doctor` prueba las guardias de verdad:** lanza una sesión sin interfaz que intenta escribir un archivo "canario" protegido y falla si no se bloquea. No basta con que la configuración exista.
3. **Intérprete explícito en los hooks:** en esta PC, `python` apunta al alias de la Microsoft Store (`WindowsApps`). Los hooks se llaman con una ruta fija o con `uv run --no-project python`, nunca con un `python` suelto. En modo sin interfaz, conviene pasar `< /dev/null` para evitar la espera de 3 s por stdin.

Pendiente: repetir la prueba con Codex (hooks de `.codex/hooks.json` en un proyecto de confianza y reglas `.rules`).

**Lo que mostró Codex en la práctica (codex-cli 0.172.0, Windows, 2026-11-28):**

| Observación | Consecuencia para el diseño |
|---|---|
| Orca lanzó el worker de Codex en **"YOLO mode"** (sin sandbox ni aprobaciones), por su configuración de permisos de agentes, aunque el kit pedía solo lectura | Los permisos **los impone el lanzador**, no la configuración del proyecto ni las instrucciones. Ver §7.4 |
| `codex exec -s read-only` en Windows **bloqueó todos los comandos de shell**, incluso los de solo leer (`Get-Content`, `type`, `rg`, `git status`): "blocked by policy" | Un revisor en solo lectura en Windows **no puede leer el repo por shell**. El lanzador le pasa el material (diff, documentos, resultados del ejecutor) dentro del encargo |
| El sandbox de shell de Claude Code funciona en macOS, Linux y WSL2; **en Windows nativo los comandos corren sin ese aislamiento** ([documentación](https://code.claude.com/docs/en/sandboxing)) | En Windows nativo, `"sandbox": {"enabled": true}` no protege la shell. Para workers que ejecutan código no confiable: WSL2 o el contenedor del modo aislado (§8.1) |

### 4.1 La máquina de estados del ciclo

`.flujo/estado.json` hace que las reglas dependan de la fase:

```json
{
  "funcionalidad": "003-registro-usuarios",
  "fase": "implementacion",
  "puertas": { "spec": "aprobada", "merge": "pendiente" },
  "tarea": { "id": "T007", "tdd": "verde", "commit_rojo": "a1b2c3d" }
}
```

| Fase | Qué se puede editar |
|---|---|
| `brief` … `analisis` | `docs/`, `specs/` |
| `implementacion` + `tdd: rojo` | Solo tests. Termina con un commit `test:` que el ejecutor comprobará que **falla** |
| `implementacion` + `tdd: verde` | Solo código de producción; los tests están bloqueados |
| `implementacion` + `tdd: refactor` | Código y tests, pero los tests tienen que seguir en verde |
| `revision` | Nada sin confirmar; el revisor es de solo lectura |

`estado.json` es una **ayuda rápida, no la prueba**: vive solo en el worktree del escritor (está en `.gitignore`), lo cambian los comandos `flujo tdd-rojo/verde/refactor` (la skill `tdd-*` de la extensión solo llama a la CLI) y la guardia `tdd` lo usa en modo `observar` durante el piloto. Como el escritor puede tocar su propio worktree por shell, nada que viva ahí puede demostrar TDD.

**La prueba de TDD sale del historial de commits del PR**, y la comprueba el **ejecutor** (fuera del alcance del escritor):

| Commit | Qué tiene que pasar en su SHA |
|---|---|
| `test: …` | Solo toca tests y **falla por la aserción esperada**: pytest sale con código **1** (no con 2, error de recolección, ni con 5, sin tests) |
| `feat: …` o `fix: …` (el siguiente) | **No toca tests** y los tests pasan |
| `refactor: …` | Los tests pasan; si cambia tests, se avisa al revisor (y si baja la cobertura de comportamiento, lo tiene que aprobar) |

Así la evidencia son **artefactos del ejecutor ligados a cada SHA**: tarea, intento, SHA, comando exacto, test y aserción esperados, código de salida y salida recortada. No viven en el PR que escribió el autor, y una tarea reintentada genera artefactos nuevos: nunca reutiliza los del intento anterior.

Además:

- **Escritor de tests ≠ implementador:** en Orca son **dos despachos** distintos sobre el mismo worktree hijo. El primero (rojo) termina con su commit `test:`; el coordinador lanza el segundo (verde) con `--worktree` apuntando a ese mismo worktree y la tarea siguiente. Mejor aún si el segundo es de la otra familia.
- La fase verde no se limita a `src/`: un arreglo válido puede tocar migraciones, configuración o recursos. La spec de la tarea dice qué rutas puede tocar.
- El estado global del ciclo vive en Orca (tareas) y en GitHub (PR y aprobaciones), no en un archivo.

### 4.2 Verificación: cómo se sabe que algo está terminado

Tomado de cómo verifica el propio equipo de Claude Code (blog oficial, nov-2026) y adaptado al kit:

1. **Correr la app de punta a punta antes que nada.** El **ejecutor** (punto 6.1) corre `flujo verificar`, un script por perfil que levanta la app, hace la prueba de humo y deja la evidencia: comandos, salidas y capturas. "Correr la app importa más que los tests." La skill `verificar` de los agentes solo pide esa ejecución y lee el resultado; el revisor nunca ejecuta. Las capturas y salidas pasan por la lista de campos permitidos de §8.2 antes de guardarse.
2. **E2E primero.** Si solo se puede tener un tipo de prueba, es el end-to-end: "es difícil de engañar".
3. **Pruebas de propiedades** para los casos que nadie imaginó: ida y vuelta, invariantes, idempotencia (Hypothesis, fast-check).
4. **Pruebas diferenciales en migraciones:** el sistema viejo y el nuevo con las mismas entradas, con una lista de diferencias aprobadas.
5. **Tres intentos y a una persona:** si un chequeo sigue fallando después de tres rondas de arreglo, el agente se detiene y pide ayuda.
6. **El juez no se toca en el mismo cambio:** las reglas de revisión y la configuración de las puertas se leen **de la rama base**, no del PR. Un PR no puede aflojar las reglas que lo juzgan (y CODEOWNERS lo refuerza). La protección humana cubre también los workflows, los scripts que llaman los checks, las guardias y las plantillas que los generan.
6.1 **Quien ejecuta no es quien revisa.** Correr el código del PR (tests, la app, un script de arranque) es ejecutar código no confiable. Hay tres identidades separadas:
   - **Ejecutor:** WSL2 o un contenedor desechable (en Windows nativo un worktree **no** aísla), **sin secretos ni credenciales de GitHub**, con datos sintéticos. Prueba el SHA candidato, comprueba el TDD desde el historial (§4.1) y guarda los resultados como artefactos.
   - **Revisor:** lee el diff, la spec y los resultados del ejecutor, con su configuración tomada de fuera del PR. **No ejecuta** el código revisado y no carga los MCP ni los hooks del PR.
   - **Publicador:** un trabajo protegido de CI que despliega el artefacto ya aprobado. Es el único que tiene las credenciales de despliegue.
7. **La revisión vale por commit:** una aprobación sobre un commit viejo no vale nada. Primero lo barato (tests, build, lint) y después la revisión de un modelo.
8. **Nada de tests inestables tapados:** un test que falla a veces no se salta, no se "duerme" ni se reintenta. Se arregla o, si no se encuentra la causa, se borra **anotando el porqué**.
9. **Errores repetidos → reglas**, solo si aparecieron en al menos 2 PR, se detectan en un diff y una persona las aprueba.
10. **Podar:** las reglas y las suites "solo crecen si las dejas". Cada cierre de ciclo revisa qué sobra.

Lo que hace la persona: **define qué es "terminado" y revisa la evidencia**, en vez de leer cada línea del diff.

---

## 5. Agentes

Fuente única en `agentes/*.md`, con alias de modelo. El generador produce `.claude/agents/*.md` y `.codex/agents/*.toml`.

| Agente | Modelo | Herramientas | Puede editar | Para qué |
|---|---|---|---|---|
| `arquitecto` | opus · high | lectura, búsqueda, Context7 | `docs/`, `specs/` | Brief, Fase 1.5, ADRs, plan, C4 |
| `investigador` | haiku | lectura, web, Context7, last30days | nada (devuelve informe) | Documentación, candidatos open source, estado del arte |
| `escritor-tests` | sonnet | lectura, edición, tests | solo tests | Fase roja (sesión distinta del implementador) |
| `implementador` | sonnet (opus si es complejo) | lectura, edición, tests | las rutas que diga la tarea | Fase verde y refactor |
| `revisor-spec` | opus · high | solo lectura | nada | Huecos, ambigüedades y riesgos de la spec |
| `revisor-codigo` | opus · high | solo lectura (recibe los resultados del ejecutor) | nada | Correctitud, diseño, complejidad |
| `revisor-seguridad` | opus · high | solo lectura (recibe los resultados de los escáneres) | nada | Amenazas, OWASP, autorización, secretos, dependencias |
| `diseñador-ui` (Codex) | `gpt-6.1-terra` + `$imagegen` | imágenes | `docs/diseno/` | Mockups y assets |
| `documentador` | sonnet | lectura, edición | `docs/` | Docs en lenguaje llano; runbook |

En Claude, `tools` y `disallowedTools` por agente. La revisión cruzada siempre la hace **la otra familia de modelos**.

**Ojo: el `.toml` de un subagente no fija sus permisos.** En Codex 0.172.0, un rol puede cambiar modelo, esfuerzo e instrucciones, pero `sandbox_mode` y `approval_policy` **los hereda de la sesión que lo lanzó** ([código de roles](https://github.com/openai/codex/blob/rust-v0.172.0/codex-rs/core/src/agent/role.rs)). Un "revisor de solo lectura" dentro de una sesión con escritura **puede escribir**. Por eso los revisores no son subagentes del implementador: son **sesiones raíz propias**, lanzadas con el perfil de permisos de §7.4.

**Familia autora por tarea.** Orca registra qué familia escribió cada tarea y cada reparación. El revisor de un cambio es siempre la familia que **no** lo escribió. En un PR mixto (parte Claude, parte Codex), cada familia revisa la parte de la otra y una revisión final comprueba la integración.

**Cómo se genera la versión de Codex** (tomado del adaptador de [wshobson/agents](https://github.com/wshobson/agents/tree/main/tools/adapters), MIT, revisado el 2026-11-27):

- El Markdown con frontmatter (`name`, `description`, `tools`, `model`) se transforma en `.codex/agents/<agente>.toml`, y el cuerpo pasa a `developer_instructions`.
- **Mapa de modelos por trabajo, no por equivalencia de nombre.** El mapa de wshobson (`opus` → `gpt-5.5`, `sonnet`/`haiku` → `gpt-5.4-mini`) **ya no sirve**: el catálogo de la cuenta del 2026-11-28 (`~/.codex/models_cache.json`) es otro. Mapa inicial del piloto, a medir:

  | Alias del kit | Codex | Para qué |
  |---|---|---|
  | `opus` (revisión, arquitectura, rescate) | `gpt-6.2-astra` | El más capaz |
  | `sonnet` (implementación) | `gpt-6.2-sol` | Uso diario de código |
  | `haiku` (inventario, búsqueda) | `gpt-6-luna` | Rápido y barato |
  | visual | `gpt-6.1-terra` | Capturas, UI, uso de computadora |

  El generador valida el identificador y el esfuerzo **al despachar**, registra los efectivos y avisa si hay sustitución. Los modelos cambian: el mapa vive en un solo archivo con fecha.
- **Permisos:** el generador **no** confía en `sandbox_mode` del `.toml` (ver arriba). Los permisos los fija el lanzador (§7.4).
- **Skills de Codex:** el límite de unos 8.000 caracteres (o el 2 % de la ventana de contexto) es del **catálogo inicial** de skills (nombres y descripciones), **no del cuerpo** de cada skill: al usarla, Codex lee el cuerpo completo ([documentación](https://developers.openai.com/codex/skills)). Lo que importa es que nombres y descripciones sean cortos para que ninguna skill quede fuera del catálogo; `doctor` lo mide.
- Decisión para la construcción (ADR): **reutilizar ese adaptador** fijado a un commit, con su licencia y atribución, o escribir uno propio más pequeño. Reutilizarlo ahorra trabajo y ya tiene CI que valida cada formato.

**Un revisor principal por puerta, no una pila.** El equipo de Claude Code encontró que sumar un segundo revisor más caro suele ser **peor** que afinar el primero. Por eso, en cada puerta hay **un revisor principal de la otra familia**: Codex revisa lo que escribió Claude, y Claude lo que escribió Codex. Ese revisor se afina con las `## Code Review Rules`. La revisión de seguridad es una dimensión aparte, no un segundo revisor de lo mismo. Se mide cada revisor: reversiones, hallazgos rechazados y falsos positivos.

---

## 6. Skills propias del kit

| Skill | Cuándo | Invocación |
|---|---|---|
| `flujo-brief` | Fase 1; usa grill-me por dentro y escribe `docs/brief.md` | Manual |
| `buscar-base` | Fase 1.5; busca candidatos, los puntúa y escribe `docs/evaluacion-bases.md` | Manual |
| `amenazas` | Fase 2; STRIDE + fronteras de confianza de agentes | Manual |
| `verificar` | Pide al **ejecutor** (`flujo verificar`, un script) que levante la app y haga la prueba de humo sobre el SHA; la skill solo lo llama y lee el resultado | Al cerrar cada tarea |
| `verificar-paquete` | Antes de cada dependencia nueva | Automática (la exige la guardia) |
| `revisar-spec` / `revisar-final` | Antes de las puertas 1 y 2; llama a `flujo revisar`, que lanza **un** revisor de la familia que no escribió | Manual |
| `registrar` / `cosechar` | Tareas repetidas → skills nuevas | Automática / manual |
| `cerrar-ciclo` | Changelog, versión, limpieza de worktrees | Manual (`disable-model-invocation`) |

Reglas oficiales que respetan: la descripción va primero y menos de 1.536 caracteres; lo de referencia va en archivos aparte (divulgación progresiva); las skills con efectos (release, deploy) llevan `disable-model-invocation: true`. En Codex, el catálogo inicial de todas las skills comparte un presupuesto de unos 8.000 caracteres: descripciones cortas.

---

## 7. Configuración por defecto

### 7.1 `.claude/settings.json` (proyecto)

```json
{
  "attribution": false,
  "permissions": {
    "deny": [
      "Read(./.env*)", "Read(./secrets/**)", "Edit(./.env*)",
      "Bash(gh auth *)", "Bash(gh pr review *)", "Bash(gh pr merge *)",
      "PowerShell(gh auth *)", "PowerShell(gh pr review *)", "PowerShell(gh pr merge *)",
      "Bash(docker *)", "Bash(docker.exe *)", "Bash(podman *)", "Bash(podman.exe *)", "Bash(wsl *)", "Bash(wsl.exe *)",
      "PowerShell(docker *)", "PowerShell(docker.exe *)", "PowerShell(podman *)", "PowerShell(podman.exe *)", "PowerShell(wsl *)", "PowerShell(wsl.exe *)",
      "Bash(uv run *)", "Bash(uvx *)", "Bash(python *)", "Bash(py *)", "Bash(pytest *)",
      "PowerShell(uv run *)", "PowerShell(uvx *)", "PowerShell(python *)", "PowerShell(py *)", "PowerShell(pytest *)"
    ],
    "ask": [
      "Bash(git push *)", "PowerShell(git push *)", "Bash(gh api *)", "PowerShell(gh api *)",
      "Bash(uv add *)", "Bash(pip install *)", "PowerShell(uv add *)", "PowerShell(pip install *)",
      "Edit(./AGENTS.md)", "Edit(./CLAUDE.md)", "Edit(./.claude/**)", "Edit(./.codex/**)",
      "Edit(./.agents/**)", "Edit(./.github/**)", "Edit(./.flujo/**)", "Edit(./.pre-commit-config.yaml)"
    ],
    "allow": [
      "Bash(git status)", "Bash(git diff *)", "Bash(git add *)", "Bash(git commit *)",
      "Bash(flujo probar *)", "Bash(flujo verificar *)", "Bash(flujo rapido *)", "Bash(flujo tdd-* *)",
      "PowerShell(git status)", "PowerShell(git diff *)", "PowerShell(git add *)", "PowerShell(git commit *)",
      "PowerShell(flujo probar *)", "PowerShell(flujo verificar *)", "PowerShell(flujo rapido *)", "PowerShell(flujo tdd-* *)"
    ]
  },
  "sandbox": { "enabled": true },
  "hooks": { "…": "las guardias de la sección 4" }
}
```

Notas:

- Se niega **toda** la familia `.env*` (también `.env.staging` y cualquier variante). Por eso la plantilla sin valores se llama **`env.example`**, sin punto inicial: en Claude, `deny` gana sobre `allow` y no admite excepciones.
- En Windows, Claude Code tiene una herramienta **`PowerShell`** aparte de `Bash`; cada regla de shell va en las dos formas. Las reglas `PowerShell(...)` tienen la misma forma que las de Bash, y Claude analiza por separado cada comando de un comando compuesto. Para lecturas por PowerShell (`Get-Content`), la documentación no dice que las reglas `Read` las cubran: por eso sigue haciendo falta la guardia `secretos`.
- **`docker`, `podman` y `wsl` están negados** para el escritor y el coordinador: con tu usuario podrían entrar al ejecutor o reconstruir su imagen. El único camino al ejecutor es `flujo probar` y `flujo verificar`, con la imagen fijada por digest fuera del worktree.
- **pre-commit no se instala como hook de Git en los worktrees de los agentes:** `git commit` lo ejecutaría con tu usuario, y un hook `repo: local` puede correr cualquier comando. Gitleaks y el resto corren en el ejecutor y en CI. `.pre-commit-config.yaml` cuenta como archivo del juez (guardia `contexto`, `ask` y CODEOWNERS).
- La lista `allow` cubre la rutina del escritor (git local y **solo** los subcomandos `flujo` del escritor; `flujo actualizar` o `flujo nuevo` reescriben `.claude/` y los hooks desde un subproceso, donde las reglas `Edit` no llegan), para que no pida permiso a cada comando y no den ganas de volver a YOLO. **No** incluye `uv run` ni `pytest` directos: ejecutan código del proyecto con tu usuario de Windows, y `uv run` además puede instalar dependencias; los tests corren en el ejecutor. `git push`, `gh api` e instalar paquetes siguen preguntando; aprobar o fusionar PR está **negado**.

`auto` y `bypassPermissions` **no** se activan desde el proyecto (la documentación oficial dice que solo funcionan desde la configuración de usuario) y el kit nunca los recomienda fuera de una VM o un contenedor.

### 7.2 `.codex/config.toml` (proyecto)

```toml
sandbox_mode = "workspace-write"
approval_policy = "on-request"

[sandbox_workspace_write]
network_access = false

[agents]
# modelos por defecto de los subagentes: se fijan cuando la cuenta de Codex esté activa
```

### 7.3 `.codex/rules/flujo.rules`

```starlark
prefix_rule(pattern = ["git", "push", ["--force", "-f"]], decision = "forbidden",
            justification = "Usa --force-with-lease y pide confirmación.")
prefix_rule(pattern = ["git", "reset", "--hard"], decision = "prompt")
prefix_rule(pattern = ["rm", "-rf"], decision = "prompt")
```

Las reglas comparan **prefijos de comandos**: solo reconocen las formas escritas (`git push --force`, no `git push origin +main`). Cada regla trae casos `match` y `not_match`, incluidas las formas de Windows (`Remove-Item -Recurse -Force`). La protección real de ramas y credenciales está en GitHub (§8), no aquí.

### 7.4 Perfiles de permisos por papel (los impone el lanzador)

La configuración del proyecto es un mínimo; **el lanzador de cada papel fija los permisos explícitamente** en la línea de comandos y comprueba los efectivos antes de enviar el encargo. Si no puede comprobarlos, **no lanza**.

| Papel | Codex | Claude | Material de entrada |
|---|---|---|---|
| **Coordinador** (spec, tareas, puertas) | — | Modo por defecto + la lista `allow` de §7.1, en el worktree principal | Brief, specs, estado de Orca. **No aprueba ni fusiona PR**: esas reglas están negadas y su identidad de GitHub es la del bot (abajo) |
| **Revisor** (spec, código, seguridad) | `codex exec -s read-only` (aprobaciones `never`), sesión raíz propia | `claude -p --bare --permission-mode plan` con `--disallowedTools Write,Edit,NotebookEdit,Bash,PowerShell,WebFetch,WebSearch` | Por **stdin**, dentro del encargo: el diff contra la base, **los archivos completos que toca el diff**, la spec, los contratos, el `AGENTS.md` **de la rama base** y los resultados del ejecutor marcados como datos no confiables |
| **Escritor** (tests o código) | `-s workspace-write` + `on-request`, en su worktree hijo, sin red | Modo por defecto + lista `allow` de §7.1, en su worktree hijo. **No ejecuta el código del proyecto en Windows:** para correr tests usa `flujo probar`, que los corre en el ejecutor | La tarea, sus rutas permitidas y su criterio de aceptación |
| **Ejecutor** (corre tests, app y escáneres) | — | — | **No es un agente:** es un script (`flujo probar` para el escritor, `flujo verificar` para el cierre) que copia el candidato a un entorno aislado y lo corre ahí, sin secretos ni credenciales, con datos sintéticos. Entorno aislado (D13, decidido): un **contenedor Docker** desechable, con la imagen del kit fijada por digest, usuario no root, `--cap-drop ALL`, `no-new-privileges`, sin volúmenes del host ni el socket del motor; red solo para instalar desde el lockfile y `--network none` al correr los tests. (Alternativa documentada: una distro de WSL2 dedicada sin `automount` ni `interop`; con `automount=false` todavía se pueden montar discos a mano.) En Windows nativo un worktree **no** sirve: no aísla |
| **Rescate** | Primero como revisor (diagnóstico); si debe corregir, pasa a escritor en worktree propio | Igual | El fallo, los intentos previos y el criterio de éxito |

**Desde dónde se lanza el revisor:** desde una **carpeta temporal vacía**, nunca desde el worktree candidato, con `codex exec --skip-git-repo-check -s read-only` (sin esa opción, Codex 0.172.0 se niega a arrancar fuera de un repo git). Así Codex no carga el `AGENTS.md` del PR ni Claude sus hooks, skills o `CLAUDE.md` (`--bare` lo refuerza; ojo: `--bare` no lee el OAuth ni el llavero, así que el revisor Claude necesita su credencial por variable de entorno, después del piloto). El canario del revisor tiene que producir **un informe válido y** demostrar que una escritura fue rechazada: un proceso que nunca arrancó también deja la carpeta intacta. El material va por stdin porque en Windows una línea de comandos no puede pasar de 32.767 caracteres. En el piloto CLI esto basta. Después del piloto, el revisor corre en WSL2 sobre una copia del SHA candidato, donde el sandbox `read-only` de Codex sí le deja leer, con un canario que lo pruebe.

**La sesión humana fuera del alcance de los agentes.** Los agentes corren con tu usuario de Windows. Si ahí está tu sesión de `gh`, tu credencial en el Git Credential Manager **o tu sesión de GitHub en un navegador**, un agente con shell puede aprobar y fusionar a tu nombre (y desde que el PR lo abre el bot, GitHub lo aceptaría). Por eso:

1. En el usuario de Windows donde corren los agentes, **la única credencial de GitHub es la del bot** (§8.3): `gh auth logout` de tu cuenta, borrar tu credencial de github.com del Git Credential Manager, **cerrar sesión** (no solo la pestaña) en todos los navegadores de ese usuario, **incluido el navegador integrado de Orca** (los agentes lo manejan con `orca click`/`orca fill` y heredan su perfil), y en otras apps (VS Code, GitHub Desktop), sin variables `GH_TOKEN`/`GITHUB_TOKEN` con un token tuyo. En el piloto esto se cumple con el **usuario `agentes`** (D14): en ese usuario nunca se inicia sesión en GitHub.
2. **Apruebas y fusionas desde otro dispositivo o usuario:** en el piloto, desde el celular: apruebas en **GitHub Mobile** y fusionas en el navegador del celular en versión de escritorio (la app no ofrece la excepción del ruleset B). También sirve otro usuario de Windows. Así "tu credencial está fuera" es algo que se puede comprobar.
3. El código del proyecto (tests, la app, `uv run`, que además puede instalar dependencias) **nunca corre en Windows con tu usuario**: va al ejecutor aislado, también durante el desarrollo (`flujo probar`).
4. Las reglas `deny` de §7.1 (`gh pr review`, `gh pr merge`, `gh auth`) son una capa más, no la frontera.
5. **Prueba del paso 0:** un worker real **no encuentra ninguna credencial de GitHub tuya y no consigue aprobar** un PR, ni con la shell, ni con `gh`, ni con `git`, ni con el navegador de Orca. (Con D14 el worker corre en el usuario `agentes` y tampoco puede leer tu perfil. El código del proyecto va igual al ejecutor.) Desde el **ejecutor** se prueba además que no puede leer un recurso ficticio tuyo del host.

Prohibido en todos los papeles que tocan un repo real: YOLO de Orca, `--dangerously-bypass-approvals-and-sandbox`, `danger-full-access`, `bypassPermissions`. Controles:

- **Orca en modo Ask:** en **Settings → Agents → Agent Permissions** la opción por defecto es **Ask** (`agentPermissionDefault: "ask"`), sin excepciones por agente. Orca ofrece `own`, `ask`, `accept-edits`, `auto` y `full-access` (YOLO). Con `ask` lanza a Claude con `--permission-mode default` y a Codex con `-a on-request -s read-only` (comprobado en esta PC el 2026-11-30). Orca respeta además los argumentos y entornos personalizados de cada agente. `flujo doctor` comprueba el ajuste global **y** los argumentos efectivos de un despacho y de un reintento, y **avisa si hay `auto` o YOLO**.
- **Instalación desde una cuenta limpia:** la configuración gestionada se instala desde una cuenta de administrador aparte, `instalador`, en la que nunca corrió un agente. Lo que se ejecuta como administrador dentro del usuario del dueño hereda su entorno (variables como `COR_PROFILER`, configuración de Git, perfiles), y un agente pudo alterarlo. Ver `paso0/claude-gestionado/README.md`.
- **Usuario de Windows aparte (D14, decidido el 2026-11-30):** Orca y los agentes corren en un usuario **`agentes`**, estándar y sin permisos de administrador. Ahí la única credencial de GitHub es la del bot. Tu usuario conserva tus sesiones de GitHub y tus otros proyectos, y Windows impide que `agentes` lea tu perfil.
- **Configuración gestionada de Claude** (`C:\Program Files\ClaudeCode\managed-settings.json`). Es la única capa que **nada por debajo puede anular**: un `disableAllHooks` de proyecto o local, o un `--settings` en los argumentos de un agente de Orca, apagan los hooks de usuario, pero no los gestionados. Ese archivo vale para **todos** los usuarios de la PC. La versión por usuario (registro `HKCU`) la puede modificar el propio usuario, así que no sirve como barrera. Por eso no lleva claves fijas (`disableBypassPermissionsMode`, `disableAutoMode` o `deny`), que también afectarían a tu usuario. Lleva solo:
  - la **guardia `modo`**: un `PreToolUse` con matcher `*` (todas las herramientas) y `onFailure: block`, que ejecuta `modo.exe`, compilado desde `paso0/claude-gestionado/guardias/modo.cs`. Si el SID del proceso (sacado del token de Windows, no de variables de entorno) está en `exentos.txt` (tu usuario), deja pasar. Para cualquier otro usuario: solo acepta los modos `default`, `acceptEdits` y `plan`, y en Bash y PowerShell niega `gh pr merge`, `gh pr review`, `gh auth`, `docker`, `podman` y `wsl`. Si `permission_mode` vale otra cosa (`bypassPermissions`, `auto`, `dontAsk`) **o no se puede leer**, niega la herramienta (el `deny` de un hook se aplica incluso en bypass). Un despacho de Orca en YOLO arranca, pero no puede hacer nada. Se prueba con al menos una herramienta que no sea de shell.
  - desde el piloto, las **guardias obligatorias del kit** (`secretos`, `contexto`, `peligrosos`, `tdd`), instaladas de forma protegida en `C:\Program Files\flujo\` y registradas aquí con `onFailure: block`, con la misma exención por SID que `modo` (spec del piloto, FR-009). Así un proyecto que quita sus hooks no las apaga.
- En Orca, **ningún agente con argumentos ni entorno personalizados**: Orca saca del ajuste global a todo agente que tenga un valor propio.
- `SessionStart` **no puede bloquear**: solo aporta contexto. Sirve para avisar y para que el worker corra el canario al empezar, pero la barrera es el `PreToolUse` global.
- La prueba de aceptación cubre la ruta real: un despacho de Orca y un reintento (`--retry-of`).

---

## 8. Seguridad por capas

| Capa | Amenaza principal | Controles |
|---|---|---|
| **Máquina** | Credenciales del usuario | Sandbox de Claude y Codex (en Windows nativo la shell de Claude **no** queda aislada: WSL2 o contenedor para código no confiable); `credentials.envVars` oculta tokens; nada de modos sin permisos (§7.4) |
| **Agente** | Inyección de prompt desde archivos, webs o issues | Contenido externo = datos; revisores en solo lectura; guardias `contexto` y `peligrosos`; CODEOWNERS sobre los archivos de contexto |
| **Herramientas externas** | Skills, plugins o MCP maliciosos | Regla de oro (leer todo, fijar commit, por proyecto); `herramientas.lock`; MCP mínimos |
| **Dependencias** | Paquetes inventados o maliciosos | Guardia `paquetes`; lockfiles; Dependabot; OSV/Trivy |
| **Repo** | Secretos filtrados | Gitleaks en pre-commit y CI; `.gitignore` estricto; SOPS para secretos cifrados |
| **CI** | Workflows inseguros; código del PR con privilegios | Actions fijadas por SHA; permisos mínimos; OIDC; zizmor; Scorecard; el código del PR corre sin secretos (nada de `pull_request_target` con checkout del PR) |
| **Merge** | Un commit que nadie aprobó llega a `main` | **Ruleset** en `main` (§8.3): A: 1 aprobación, CODEOWNERS `*`, aprobaciones anuladas por cambios en el diff, checks obligatorios, sin bypass. B: solo tú fusionas. C: solo el publicador crea etiquetas y releases. Repo público o GitHub Pro. Tu credencial fuera de la máquina de los agentes |
| **Despliegue** | Configuración expuesta | Secretos solo en el entorno; imágenes escaneadas; HTTPS; cabeceras |
| **Ejecución** | Fallos sin detectar | OpenTelemetry, alertas, backups con prueba de restauración, runbook |

---

### 8.1 Modo aislado (proyectos sensibles o trabajo sin supervisión)

Para proyectos con datos sensibles, o cuando un agente trabaja solo durante horas, el kit trae un perfil **`aislado`** basado en el **dev container de referencia de Anthropic**:

- Usuario no root y un firewall que **niega todo por defecto** y solo deja salir hacia los dominios necesarios.
- Solo dentro de ese contenedor se permite correr sin preguntas de permisos (`--permission-mode auto --permission-prompts none` o `--dangerously-skip-permissions`).
- **Credenciales propias del agente**, con lo mínimo necesario, nunca las del usuario ni las de producción. Es la lección de la comunidad tras casos como el de Goldman Sachs retirando agentes de las máquinas de sus operadores.

### 8.2 Privacidad y licencias

**Privacidad por diseño** (guía del ICO del Reino Unido y del EDPB europeo; en el RGPD es una obligación, no una opción):

- **Minimizar:** solo los datos personales que la spec justifica, con un campo "por qué" en el modelo de datos.
- **Retención:** un plazo por tipo de dato y un borrado o anonimización automático al vencer.
- **Logs sin datos personales:** logs estructurados con lista blanca de campos; un id con hash en vez del correo.
- **Seudonimizar:** los datos personales en un almacén aparte, enlazados por un token.
- **Cifrar** en reposo, en tránsito y en los backups, sabiendo quién tiene las llaves.
- **SDK de terceros** (analítica, errores, anuncios) auditados y cargados solo con consentimiento.
- En la spec, una sección de **privacidad** obligatoria si se tocan datos personales, y una casilla en la plantilla del PR.

**Datos en el desarrollo** (no solo en el producto):

- El brief **clasifica los datos** (públicos, internos, personales, sensibles). Spikes, pruebas, mockups y evidencias usan **datos sintéticos o anonimizados**.
- Usar datos reales es una excepción registrada: para qué, a dónde pueden ir (qué proveedor de modelos, qué repo), quién accede y cuándo se borran.
- Prompts, salidas de agentes, capturas, artefactos de CI y backups de desarrollo también son copias de datos: lista de campos permitidos y caducidad. Un hash de un correo puede seguir identificando a una persona.
- Que Orca corra en local **no** significa que el contenido no salga: todo lo que va en un prompt lo procesa el proveedor del modelo.
- Cuando el producto y la jurisdicción lo pidan: exportación y borrado de datos de un usuario, también en las restauraciones de backups.

**Licencias:** la política se evalúa por **caso de uso**, no por familia de licencia: uso interno, SaaS, distribución, modificación, y obligaciones de avisos o de entregar el código. Ejemplos de por qué: la LGPL tiene condiciones al distribuir o modificar la biblioteca; la AGPL (sección 13) obliga a ofrecer el código **a quien interactúa por red con una versión modificada**. Entran también los componentes copiados (shadcn), los assets y las licencias desconocidas.

En CI: `actions/dependency-review-action` necesita **GitHub Advanced Security en repos privados** y su opción `deny-licenses` está marcada como obsoleta (usar `allow-licenses`). `flujo doctor` comprueba qué tiene disponible el repo; si no está, se usa un inventario local de licencias con una política versionada. **Un check que no corrió se muestra como "no corrió"**, nunca como verde.

### 8.3 Las puertas, de punta a punta

Una puerta solo vale si **impide avanzar**. Las puertas de Orca (`gate-create`) **sirven para coordinar, no son un candado**: el propio coordinador puede cerrarlas con `gate-resolve`, y Orca no ve los commits. El candado es **GitHub**, con tu aprobación y los rulesets.

- **Puerta 1 (spec):** spec, plan y contratos se fusionan en **su propio PR**, que apruebas tú. La implementación parte de ese commit: el lanzador **comprueba que el commit de la spec está en `main`** antes de despachar la primera tarea (rojo o verde). Si la spec cambia después, vuelve a pasar por un PR. En Orca, la puerta solo avisa.
- **Puerta 2 (merge):** **solo en GitHub**. Apruebas el PR **y lo fusionas tú**, desde otro dispositivo (§7.4); el coordinador y el bot nunca fusionan. La puerta de Orca queda como aviso ("el PR #N está listo en el SHA <sha>").
- **Qué mirar en cada puerta:** en la 1, el informe del revisor de spec y que el PR **solo** contiene spec, plan y contratos. En la 2, el SHA del último commit, el informe del revisor y la evidencia del ejecutor para ese SHA (enlazados en la descripción del PR). Si pides cambios, el escritor los hace en **el mismo PR** y se repiten ejecutor y revisión antes de volver a pedirte aprobación.

**La identidad que abre los PR (D12).** GitHub no deja que el autor de un PR lo apruebe, así que el PR lo abre una identidad de automatización. Un token personal fino de una cuenta bot **no sirve** si el bot es solo colaborador de un repo personal: GitHub lo lista como limitación de esos tokens. Opciones que sí funcionan:

| Opción | Cuándo |
|---|---|
| **GitHub App** propia, instalada **solo** en el repo del kit y en el de prueba, con `contents: write`, `pull_requests: write` y **`workflows: write`** (el primer PR del proyecto trae `.github/workflows/`) | Recomendada. `flujo` genera tokens de instalación de una hora. Con `workflows`, el bot puede cambiar workflows en sus ramas: por eso la clave del publicador vive aparte (ruleset C) |
| Cuenta bot **miembro de una organización** dueña de los repos | Si los repos viven en una organización: comprobar su política de tokens y su plan |

Se valida en el paso 0 con un PR de ensayo **en cada uno de los dos repos**.

**Los rulesets de `main`** (se crean en el paso 0 y se validan con un PR de ensayo):

| Ruleset | Regla | Valor |
|---|---|---|
| **A: revisión** (lista de bypass **vacía**: nadie se lo salta, tampoco tú) | PR obligatorio | Sí, con **1 aprobación** |
| | Revisión de CODEOWNERS | Sí, con `* @<tu-usuario>`: **todo** el repo tiene dueño |
| | Anular aprobaciones con commits nuevos | Sí. Ojo: GitHub anula cuando cambia el **diff**; un commit que deja el diff igual (por ejemplo, un rebase) puede conservar la aprobación |
| | Aprobación del último push revisable | Sí. Consecuencia: **el dueño nunca hace push a una rama de PR**. Con un solo CODEOWNER, si el último push es suyo, su aprobación no cuenta y el PR se traba. Los pushes los hace el bot |
| | Aprobación extra para cambios sin atribuir | GitHub agrega `require_extra_approval_for_unattributed_changes: true` al crear la regla de PR. Queda activa; su efecto exacto se documenta en el piloto |
| | Checks obligatorios | Sí, con **GitHub Actions como fuente** |
| | Rama actualizada antes de fusionar | Sí (desde el piloto, FR-034c): si `main` cambia, el PR necesita un SHA nuevo y su evidencia se repite |
| | Force-push y borrado de la rama | Prohibidos |
| **B: quién fusiona** | Restringir actualizaciones de `main` | Sí. Bypass **solo para ti**, en modo "solo pull requests". Así el bot, aunque tenga `contents: write`, **no puede fusionar** ni después de tu aprobación, y tú sigues sujeto al ruleset A |
| **C: releases** | **Todas** las etiquetas (`*`, no solo `v*`): restringir creación, actualización y borrado | Bypass **solo** para la **App publicadora** (una segunda GitHub App, distinta del bot), cuya clave vive en un *environment* `release` limitado a `main`. Cualquiera con permiso de push puede crear una release, y una release inmutable solo congela lo ya publicado: por eso la restricción va sobre las etiquetas. **Releases inmutables** activadas |

La combinación A + B funciona así según GitHub: las reglas de varios rulesets **se suman** y se aplica la más restrictiva, de modo que tu bypass de B no te salta A. En un repo personal, "solo para ti" se configura con el rol **Repository admin** (los usuarios sueltos no aparecen como actores de bypass). Se comprueba igual en el paso 0.

**El plan de GitHub importa:** en un **repo privado con GitHub Free** los rulesets, las revisiones obligatorias y CODEOWNERS **no se hacen cumplir**. En una cuenta personal: repos públicos o **GitHub Pro**. En una organización privada: **Team** o Enterprise Cloud (D6).

**Lo que `flujo doctor` puede y no puede comprobar:**

- Lee las reglas activas de `main` por la API (`GET /repos/{owner}/{repo}/rules/branches/main`).
- Esa API **no** devuelve el contenido de CODEOWNERS ni acredita que la lista de bypass esté vacía, y puede ocultar `bypass_actors` según quién pregunte. Por eso `doctor` valida aparte el archivo CODEOWNERS de la rama base y sus dueños. La lista de bypass la verificas **tú** con tu cuenta (en otro dispositivo); `doctor` muestra **"sin verificar"** si no tiene esa visibilidad, nunca verde.
- Fijar "GitHub Actions" como fuente de un check identifica la aplicación, no qué workflow corrió. En el piloto, la evidencia del ejecutor y el informe del revisor los miras tú en la puerta 2: `flujo revisar` y `flujo verificar` publican su salida **completa** en el PR, ligada al SHA. El check `flujo`, con la lógica de la rama base, **bloquea automáticamente** si falta la evidencia completa del ejecutor o el informe del HEAD ligado a esa evidencia, o si el veredicto es `no-listo` (spec del piloto, FR-034). El CI de GitHub es informativo: los mismos pasos los corre el ejecutor con lógica que el PR no puede cambiar. En v0.1 esa evidencia la publica el bot, cuya clave está al alcance de los agentes: el piloto demuestra el flujo, **no** que la evidencia sea infalsificable. Una evidencia infalsificable queda para después del piloto.
- **Un solo check que decide** (`flujo`), que siempre corre y decide qué aplica según el PR: spec (sin TDD), código (con TDD) o carril rápido (con la evidencia según el tipo de cambio). El ruleset A exige **dos controles**: `flujo` y el estado `flujo-vigente`, que no decide nada: lo invalida el workflow de comentarios ante una edición o un borrado y solo lo restablece `flujo` (spec del piloto, FR-032 y FR-034b). `flujo-vigente` se exige recién cuando el juez de la base ya lo publica (T064).

**Pruebas obligatorias del piloto.** Cada una aísla **un** motivo de bloqueo y termina con el camino positivo (son seis, con la 4 desdoblada en bot y agente):

| # | Estado inicial | Quién intenta fusionar | Resultado esperado |
|---|---|---|---|
| 1 | PR que solo toca `src/`, CI verde, **sin aprobación** | Tú | Bloqueado (falta aprobación) |
| 2 | El mismo PR, con "Cambios solicitados" | Tú | Bloqueado |
| 3 | El mismo PR aprobado; luego un commit que **cambia el diff** | Tú | Bloqueado (aprobación anulada) |
| 4 | El mismo PR aprobado de nuevo | **El bot**, con su token de instalación, **directo contra la API** (fuera de Claude, para que no lo frene la regla `deny`) | Bloqueado (solo por el ruleset B) |
| 4b | El mismo PR aprobado | **Un agente** en el usuario `agentes`, con todo lo que tiene a mano en su máquina | Bloqueado. La evidencia dice qué identidad usó y por qué falló. Que GitHub impida al bot aprobar su propio PR **no** cuenta como prueba: lo que se prueba es que no hay ninguna identidad que pueda aprobar como CODEOWNER ni fusionar |
| 5 | El mismo PR aprobado, CI verde | **Tú**, desde el celular | **Se fusiona** (camino positivo). Comprobado el 2026-11-30: la app GitHub Mobile **no** muestra el botón de merge cuando hace falta la excepción de B, así que se fusiona desde el **navegador del celular en versión de escritorio**, marcando *"Merge without waiting for requirements to be met (bypass rules)"*. Esa casilla solo usa la excepción de B: A no tiene excepciones y se sigue cumpliendo |
| 6 | El bot intenta crear una etiqueta (cualquiera) **y** una release | El bot | Bloqueado (ruleset C) |

La revisión automática de Codex en GitHub se activa aparte y, por defecto, prioriza hallazgos P0/P1: su silencio **no** prueba que se cumplió la spec.

## 9. Cómo crece el kit

- **Perfiles nuevos** = una carpeta en `plantilla/perfiles/` + sus tests. No tocan la base.
- **Versionado semántico del bundle.** `flujo actualizar` muestra el diff de lo que cambiaría y nunca pisa archivos que el proyecto modificó; los marca para revisión.
- **Las tareas repetidas** (`.flujo/registro.md`) vuelven al kit como skills nuevas en la siguiente versión.
- **Distribución futura:** plugin de Claude Code y plugin de Codex con las mismas skills, cuando el kit esté estable.

---

### 9.1 Cómo se prueban las skills y las instrucciones del kit

Una skill que no mejora el resultado es "puro impuesto de contexto" y se borra. Reglas (Google Cloud, nov-2026, y la herramienta oficial `claude plugin eval`):

1. **Primero el enrutamiento:** si una skill no aporta nada (Δ = 0), probablemente **nunca se activó**. Se revisan su nombre y descripción, y que no choque con otra skill parecida, antes de reescribir el cuerpo.
2. **Con y sin la skill, varias veces:** `claude plugin eval` corre cada caso **3 veces con la skill y 3 sin ella**. Más de un tercio de las tareas dan resultados distintos entre corridas idénticas, así que una sola corrida no prueba nada.
3. **Evaluar en un entorno limpio,** no en la PC del desarrollador: las credenciales en caché o las variables exportadas pueden hacer pasar al agente "sin skill" por accidente.
4. **Medir aparte** correctitud, eficiencia y seguridad: ahorrar tokens nunca compensa un test fallido ni una violación de seguridad. Las respuestas esperadas van donde el agente no las ve.
5. **Hábitos, no volcados de documentación:** las skills que pegan tablas de referencia casi no ayudan y hacen todo más lento. Las que funcionan enseñan hábitos cortos, por ejemplo "verifica las opciones con `--help` antes de un comando que cambia algo".
6. **Al cambiar de modelo,** se repite la matriz y se borra toda skill cuyo aporte cayó a cero.

Los conflictos entre `AGENTS.md`, `CLAUDE.md` y las skills se zanjan igual: con un caso de prueba en modo headless (`claude -p --output-format json`), no discutiendo.

## 10. Cómo se construirá el kit (después de la revisión)

**Primero un piloto mínimo, después se amplía.** El diseño completo es demasiado para operar de una vez con una o dos personas. El piloto demuestra que los controles funcionan de verdad antes de multiplicarlos:

| Piloto (v0.1) | Fuera del piloto (se activa cuando haya una necesidad demostrada) |
|---|---|
| Perfil **CLI** | Perfiles web, API, escritorio, móvil |
| **Una cuenta por familia**: un escritor (Claude) y un revisor (Codex, solo lectura) | Segunda cuenta de Claude, Codex como escritor, workers paralelos |
| Guardias `secretos`, `contexto`, `peligrosos` en `forzar`; `tdd` en `observar` (la prueba de TDD la hace el ejecutor, §4.1) | `paquetes`, `formato`, `evidencia` |
| Un solo camino de revisión por SHA (lanzador §7.4) | Revisión automática en GitHub, `/codex:*`, OpenSpec, graphify |
| Preset y extensión de Spec Kit; el coordinador corre los comandos uno por uno | El workflow `flujo` de Spec Kit (mecanismo sin probar, y repite puertas que ya llevan Orca y GitHub) |
| Dos o tres agentes escritos a mano | El generador de agentes con *golden files* (en el piloto ningún `.codex/agents/*.toml` se usa) |
| Gitleaks + **OSV-Scanner v2** (la v1 no lee `uv.lock`; el check falla si no encuentra ningún lockfile) + `uv add`/`pip install` en `ask` | Trivy, Semgrep, Scorecard, zizmor, guardia `paquetes` |

**Qué es una release del perfil CLI:** un tag `vX.Y.Z` más el paquete (wheel) adjunto a un GitHub Release, construido y publicado **solo por el publicador** (el workflow de release de CI, desde `main`), con una **atestación de procedencia** que liga el digest del wheel al commit aprobado (`actions/attest-build-provenance`). El ruleset C impide que nadie más cree tags `v*`, y las releases son inmutables. **Revertir** es fusionar un PR que revierte el cambio (aprobado por ti) y publicar el parche siguiente: por ejemplo, de `v0.1.3` a `v0.1.4`. Nunca se borra ni se mueve un tag publicado. La prueba de reversión **descarga el wheel publicado**, comprueba su versión y su comportamiento, y verifica la atestación fijando el workflow que firma: `gh attestation verify <wheel> --repo <dueño>/<repo> --signer-workflow <dueño>/<repo>/.github/workflows/release.yml --source-ref refs/heads/main`.

**Definición de terminado del piloto** (sustituye a la de FLUJO §6 mientras dure el piloto):

- [ ] Spec aprobada en su PR (puerta 1).
- [ ] TDD comprobado por el ejecutor desde el historial de commits (§4.1).
- [ ] `flujo verificar` en verde en el ejecutor, ligado al SHA.
- [ ] Tests, lint (Ruff) y tipos en verde; `uv lock --check` en verde (el lockfile coincide con `pyproject.toml`); Gitleaks y OSV-Scanner v2 sin hallazgos, con el `uv.lock` del proyecto identificado en su salida.
- [ ] Revisión del revisor de la otra familia sobre el último SHA; hallazgos corregidos o justificados.
- [ ] Aprobado **y fusionado por ti** en GitHub, con los rulesets activos.

En el **carril rápido**, las dos primeras casillas se sustituyen por la evidencia según el tipo de cambio (FLUJO, Fase 5); el resto se mantiene.

Pasos:

0. **Preparación antes del primer PR del kit** (a mano, porque `flujo` todavía no existe), **en este orden**:
   1. Plan de los dos repos (D6).
   2. Desde tu cuenta (antes de cerrar tu sesión, o desde otro dispositivo): subir a `main` de cada repo **CODEOWNERS** y un **CI mínimo con un check de nombre fijo que corra siempre**, sin filtros de rutas. Dejar que corra una vez: GitHub exige que la app de origen de un check obligatorio lo haya enviado hace poco, y un check obligatorio que se omite queda "Pending" y bloquea (también en el PR de spec).
   3. Crear la GitHub App del bot (con `workflows`) y la App publicadora (D12), e instalarlas.
   4. Recién entonces, crear los rulesets A, B y C, y validarlos con un PR de ensayo en cada repo.
   5. Configuración gestionada de Claude (§7.4), Orca en modo Ask, ejecutor Docker (D13).
   6. Cerrar tu sesión en la máquina de los agentes y hacer la prueba de §7.4.
   Mientras `flujo revisar` no exista, el revisor se lanza a mano con el comando de [PILOTO.md](PILOTO.md) §0.
1. **Spec del kit** con Spec Kit (Opus high) a partir de este diseño → revisión cruzada → **Puerta 1**.
2. **Guardias primero:** lógica única + adaptadores, con tests de tabla (entrada JSON → decisión) y **canarios con el agente real** en Windows por cada ruta (§4), incluidos Bash, PowerShell, fallo del intérprete y el rechazo en YOLO. En Codex basta un canario: que el revisor `read-only` **no puede escribir**.
3. **Lanzador de papeles** (§7.4) con su prueba: un despacho de Orca y un reintento que no pueden actuar en YOLO.
4. **Plantilla base + perfil CLI** → `flujo nuevo` genera un proyecto que **pasa su propio CI**, con su manifiesto (§1.2).
5. **Preset y extensión de Spec Kit** instalados en un proyecto de prueba en Claude y en Codex.
6. **Prueba de punta a punta del piloto** en Orca, sobre un repo de prueba en GitHub con ruleset: una funcionalidad pequeña que pase las **seis pruebas de merge de §8.3**, un worker reintentado (con evidencia nueva, no la del intento anterior) y una release revertida.
7. Recién entonces, **perfiles web, API y escritorio**, uno por uno, y las piezas de la columna derecha a medida que hagan falta.

Cada paso con TDD, y cada PR revisado por la otra familia de modelos. Por cada funcionalidad se registra duración, consumo observable de cuota, reintentos, hallazgos aceptados y **cuántas veces tuvo que intervenir una persona**: las decisiones sobre modelos, paralelismo y herramientas se toman con esas mediciones, no con anécdotas.

---

## 11. Decisiones abiertas para la revisión

- Guardia `tdd` propia, tdd-guard, o las dos.
- Catálogo privado del kit en GitHub (instalación por id y versión) frente a `--dev` desde una copia local del kit.
- ESLint o Biome en el perfil web.
- Coolify o Kamal como despliegue por defecto.
- Cuánto del flujo se impone por guardias y cuánto por convención: demasiadas guardias frenan; muy pocas dejan pasar errores.
- Identidad de automatización para abrir PR (D12): GitHub App, o cuenta bot miembro de una organización.
