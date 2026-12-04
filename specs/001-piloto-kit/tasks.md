# Tasks: Piloto del kit flujo (v0.1)

**Input**: Design documents from `/specs/001-piloto-kit/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests y fronteras de commit** (constitución II, research R7):

- Cada tarea **"Test: …"** es **un** commit `test:` que declara (`flujo tdd-rojo`, o a mano hasta
  T052) los *node id* y la falla esperada (tipo y fragmento del mensaje) y falla ahí. La tarea
  **inmediatamente siguiente** es **un** commit `feat:` que no toca tests y deja en verde esos mismos
  tests. Nunca hay dos `test:` seguidos ni un `feat:` sin su `test:` justo antes.
- Los tests importan los nombres nuevos **dentro** del cuerpo del test, para que la falla del rojo
  ocurra en el test y no en la recolección.
- Archivos de infraestructura (workflows, Dockerfile, instaladores, configuración de plantillas)
  son producción: llevan su par con un **test de forma**.
- Documentación (`docs/`, `README.md`, `AGENTS.md`, `CLAUDE.md`) y registros van en commits `docs:`
  aparte, nunca dentro de un `test:` o un `feat:`.
- Una tarea puede tener más de un commit (por ejemplo, el `feat:` y después un `docs:` con el bloque
  del README), pero sus fronteras son las de arriba.
- La fase 1 es la **excepción de arranque** de la constitución II (andamiaje sin lógica, anterior a
  pytest): sus commits son `chore:`/`docs:` y la juzgan la revisión y el dueño (`arranque.yml` nace
  en esa fase y todavía no está en su base). Hasta T057, el
  recorrido TDD lo comprueba el revisor con el log por commit de `arranque.yml`; desde T057,
  `flujo verificar`.
- Las tareas **(canario)** o **(dueño)** no son de código: dejan un registro en `docs/piloto/`.
  Nunca escriben en `specs/` (congelada por la puerta 1): si lo observado cambia una decisión, se
  abre un PR de puerta 1 y las tareas siguientes usan el `tree` nuevo de la spec.

**Hitos**: **H1** = fases 1 a 4; **H2** = fases 5 y 6; **H3** = fases 7 a 9. Cada fase cierra con su
PR (puerta 2), abierto por el bot en borrador y revisado por Codex. Lo que se instala desde
`instalador` va en **dos PR**: el del componente (aprobado y luego instalado desde su SHA) y el del
registro operativo contra ese SHA.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: el orden con las otras [P] de su grupo no importa (en el piloto hay un solo escritor)
- **[Story]**: historia de la spec (US1 a US7)

---

## Phase 1: Setup (Shared Infrastructure)

- [ ] T001 `chore:` crear `pyproject.toml` (paquete `flujo`, backend `uv_build` con
  `module-root = "cli"`, entry point `flujo`, Python ≥ 3.12, grupo dev con pytest, Ruff y mypy),
  configurar Ruff y mypy estricto, `.gitignore` de la raíz, y generar `uv.lock`
- [ ] T002 [P] `docs:` `AGENTS.md` y `CLAUDE.md` del kit (menos de 200 líneas)
- [ ] T003 [P] `chore:` `herramientas.lock`: entradas nuevas para **Codex CLI** (0.172.0),
  **Claude Code** (la versión instalada en `agentes`, con cómo se impide su actualización automática
  allí, por ejemplo `DISABLE_AUTOUPDATER=1`; decisión del dueño) y **`uv`** (0.13.10), cada una con
  fuente, artefacto, hash, fecha y revisor; `pyjwt` y `cryptography`; el lock de dependencias de
  `specify-cli` y cómo lo consume su instalación; grill-me revisado y fijado; artefactos **Linux** de
  Gitleaks y OSV-Scanner v2 (aparte de los de Windows) con la aclaración de qué cubre cada SHA256;
  una entrada reservada para la **imagen del ejecutor**, que T046 llena con el digest de la imagen
  base (el ID de la imagen construida en esta PC, que depende de la construcción local, lo registra
  T056 en ESTADO.md); columnas "versión instalada" y "versión verificada" (PREPARACION §3.2.6)
- [ ] T004 `chore:` workflow de arranque `.github/workflows/arranque.yml` y su lógica de juicio
  (incluida la condición del nombre nuevo de research R7) como **juez de la base**
  (`pull_request_target`, `permissions: {}`, sin secretos, sin caché compartida, acciones fijadas
  por SHA): checkout de la base para la lógica que juzga, filtra y publica, y de cada SHA del PR en
  otra carpeta; Ruff, mypy y pytest con JUnit corren **dentro de un contenedor** (`--network none`,
  montando solo la copia del candidato), en el HEAD y en cada commit del PR, **sin volcar la salida
  cruda al log**; arma por SHA un resumen con campos fijos
  (código de salida, total recogido, trailers `Flujo-Tests:`/`Flujo-Falla:`/`Flujo-Nombre-Nuevo:`, estado de cada *node
  id* declarado con tipo y fragmento del mensaje, veredicto del par) y pasa Gitleaks sobre él antes de
  publicarlo como log y artefacto (research R13). Distingue la fase 1 (sin tests: código 5 esperado)
  del rojo esperado de un `test:`. Se ensaya en un PR de prueba antes de juzgar pares con él: un
  verde que omite el test declarado → veredicto de rechazo en el resumen; un rojo con
  `AttributeError` declarado (tipo y fragmento coincidentes) sobre un nombre que **ya existía**
  (una función existente devuelve `None` y el test falla en `.strip()`) → rechazo, y su control
  positivo, un rojo que declara con `Flujo-Nombre-Nuevo:` un atributo que el `feat:` introduce →
  aceptado; dos módulos con el mismo nombre de atributo, el rojo declara `modulo_a:procesar` pero
  falla en `modulo_b.procesar` y el verde arregla esa consulta e introduce el declarado → rechazo, y
  un `'<Clase>' object has no attribute` → rechazo (condición del nombre nuevo de research R7, la
  misma que el ejecutor); dos aserciones del mismo test con idéntico tipo y mensaje y la falla en la
  anterior a la línea declarada en `Flujo-Falla:` → rechazo, y un `AssertionError` lanzado dentro de
  una función de producción llamada desde la línea declarada → rechazo (punto de la aserción de R7); un test que imprime un
  marcador sintético → el marcador no aparece en el log, el resumen ni el artefacto; un PR que
  **cambia `arranque.yml` o su lógica** para aceptar el test omitido → el artefacto que recibe el
  revisor trae el rechazo de la versión de la base
- [ ] T005 (dueño + canario) Preparar el `CODEX_HOME` dedicado del revisor
  (`C:\Users\agentes\.flujo\codex-revisor\`, con su sesión; el dueño inicia sesión) y **ensayar el
  procedimiento manual único** de PILOTO.md §0 con material sintético y un remoto local: SID
  distinto; `CODEX_HOME` con `AGENTS.md` o `mcp_servers`; sesión previa con el encabezado ausente o
  con un valor inesperado; marcador en el encargo; marcador en un commit intermedio que el siguiente
  borra; marcador solo en el **título** y, aparte, solo en el **cuerpo** de un PR → en los fallos
  previos al envío, **cero bytes** del encargo real enviados, y en los de título o cuerpo **cero
  solicitudes** de creación o edición a la API, con un diagnóstico que no muestra el valor; push con el
  marcador en un commit intermedio → el remoto local **no recibe ningún objeto nuevo**; push con el
  historial limpio y la rama que avanza entre el escaneo y el push → el remoto recibe **el SHA
  limpio escaneado y no** el commit posterior (se comprueba qué objetos recibió); el caso limpio
  llega con `sandbox: read-only` y `approval: never`. Después, repetir con este procedimiento la
  revisión de la spec 001 y archivar el informe en `docs/piloto/`. Registro en
  `docs/piloto/procedimiento-manual-<fecha>.md`

---

## Phase 2: Foundational (Blocking Prerequisites)

- [ ] T006 Test: códigos de salida 0/1/2/3 y despacho de subcomandos, en `tests/unit/test_cli.py`
- [ ] T007 Esqueleto `cli/flujo/__main__.py` y `cli/flujo/cli.py` (contrato `contracts/cli.md`)
- [ ] T008 Test: `identidad` (SID igual al de `instalacion.json` → permitido; distinto, ilegible o
  ausente → código 3), en `tests/unit/test_identidad.py`
- [ ] T009 `cli/flujo/identidad.py` (SID del token con `ctypes`)
- [ ] T010 Test: detector de salida (marcador sintético en encargo, informe, evidencia y en un
  commit intermedio que el siguiente borra, contra un remoto de prueba local → se detiene antes de
  transferir y nombra archivo, commit y regla sin el valor; la rama avanza entre el escaneo y el
  push → el remoto recibe solo el SHA escaneado; contenido limpio pasa entero), en
  `tests/unit/test_secretos_salida.py`
- [ ] T011 `cli/flujo/secretos_salida.py` (Gitleaks sobre el contenido)
- [ ] T012 Test: `github_app` con HTTP y Git simulados (JWT, token revocado, token nunca en argumentos
  ni en la salida, Git sin hooks ni configuración global, detector sobre cada commit nuevo antes del
  push, detector sobre el título y el cuerpo finales antes de crear o editar el PR (con historial
  limpio y el marcador solo en el cuerpo, o solo en el título, la API recibe cero solicitudes y el
  diagnóstico no muestra el valor), PR
  en borrador, asignación, campo `Spec:` con identificador, partición, encabezados con `pr`, índice
  con intentos `pendiente`/`completo`, paso a borrador antes de un intento), en
  `tests/unit/test_github_app.py`
- [ ] T013 `cli/flujo/github_app.py`
- [ ] T014 Test: `flujo pr abrir`, `flujo pr listo` (rechaza con un intento pendiente, con una marca
  duradera de intento sin reconciliar —también tras reiniciar la CLI—, con el último check en verde
  pero con otro digest de `entradas` (cambió el índice, el campo `Spec:` o la etiqueta de workflows), con el candado tomado por un intento, y durante el arranque
  responde que lo pasa el dueño), `flujo pr cotejar` (todas las partes con su digest → `integro`;
  una parte con solo el texto de un hallazgo cambiado, una parte ausente o una sin encabezado →
  `alterado`; una parte que cambia entre la primera y la segunda lectura → `alterado`; solo cuenta
  comentarios del bot; el comentario `flujo:cotejo` nombra HEAD, intento e inicio de la lectura),
  `pr abrir` con un HEAD que ya es el de otro PR abierto → rechazo, y `flujo
  puerta1` (spec en `main` → identificador; ausente → rechazo), en `tests/unit/test_pr.py`
- [ ] T015 `flujo pr abrir`, `flujo pr listo`, `flujo pr cotejar` y `flujo puerta1`
- [ ] T016 (canario) En `flujo-prueba`, con un workflow mínimo de prueba: el SHA del evento
  `pull_request_target`, el del resultado, su productor y el estado que consume el ruleset; que
  editar la descripción y `ready_for_review` vuelven a correr el check; que el bot puede pasar un PR
  a borrador; un segundo workflow con un job también llamado `flujo`; un rebase con el mismo diff;
  **dos PR con el mismo HEAD** (dos ramas en el mismo commit), uno con evidencia completa y otro sin
  ella, los dos listos y aprobados → qué decide GitHub para cada uno después del verde del primero;
  y el **estado `flujo-vigente`**: que un workflow de `issue_comment` con `statuses: write` puede
  ponerlo en `pending` en el HEAD del PR, que el ruleset lo consume junto a `flujo`, y un **fallo
  controlado** del workflow de comentarios antes y después de ese paso con el PR listo y aprobado
  (después → GitHub rechaza el merge); y una **evaluación vieja** del check en curso que ya leyó las
  partes cuando otra edición invalida `flujo-vigente`, con la evaluación nueva retenida y el PR listo
  y aprobado y los demás requisitos cumplidos → la decisión real de GitHub se observa **mientras el `success` viejo está visible y antes de su relectura correctiva** (un paso de espera entre ambos), y tiene que ser rechazo. Registro en `docs/piloto/check-asociacion-<fecha>.md`
  **antes** de T060; si cambia R8 o R9, PR de puerta 1

**Checkpoint**: `flujo pr abrir` abre un PR real del kit como el bot, en borrador y asignado.

---

## Phase 3: User Story 1 - Guardias que bloquean de verdad (Priority: P1) 🎯 MVP

**Goal**: FR-001 a FR-009, FR-045 a FR-047. **Independent Test**: quickstart V1.

- [ ] T017 [US1] (canario) Hooks de Claude (FR-047, decisión del dueño): comprobar en la
  documentación oficial y en una prueba aislada si `allowManagedHooksOnly` existe en la versión de Claude
  Code fijada en T003 y qué apaga; si el hook de estado de Orca (`orca-agent-hook.exe`) puede registrarse en la
  configuración gestionada para todos los usuarios (su ruta varía por usuario) sin romper el estado
  que muestra Orca, en `agentes` y en el usuario del dueño. Para (B), si Orca ofrece un punto de
  control que corre antes de arrancar Claude en el worktree y el usuario de **cada** despacho y
  reintento **y del coordinador** en el worktree principal; si no lo ofrece, (B) queda sin validar.
  Para las dos, el canario incluye el **arranque en frío del coordinador** con un hook marcador ya
  presente en el worktree principal antes de abrir Orca. Elegir (A) o (B) de research R13 y registrarlo
  en `docs/piloto/hooks-claude-<fecha>.md`; el dueño confirma antes de T032 (si ninguna valida, la
  decisión vuelve a él). Que las variables `GIT_CONFIG_*` ganan a la configuración de repo y de usuario del Git
  instalado se comprueba aquí también

PR A (componente):

- [ ] T018 [US1] Test: tablas de los adaptadores de Claude y Codex (rutas de `apply_patch`, `ask` →
  `deny`), en `tests/unit/guardias/test_adaptadores.py`
- [ ] T019 [US1] `guardias/evento.py`, `guardias/decision.py` y `guardias/adaptadores/`
- [ ] T020 [US1] Test: reconocedor de shell (Bash y PowerShell, alias, abreviaturas, renombrados,
  envoltorios `cmd /c`, `powershell -c`, `Start-Process`), en `tests/unit/guardias/test_shell.py`
- [ ] T021 [US1] `guardias/shell.py`
- [ ] T022 [US1] Test: tablas de `secretos`, `contexto` (escrituras por shell a archivos del juez y
  cualquier escritura en `.git/`), `peligrosos` (ejecución local, invocación directa de un script del
  repo, sobreescribir `core.hooksPath`, definir `filter.*`, `diff.*` o `merge.*` con `git config` o `-c`) y `tdd`, en `tests/unit/guardias/test_reglas.py`
- [ ] T023 [US1] `guardias/secretos.py`, `contexto.py`, `peligrosos.py` y `tdd.py`
- [ ] T024 [US1] Test: `hook.py` (JSON inválido, excepción o guardia desconocida → `deny`; usuario
  exento por SID → pasa; modos de la instalación protegida y el proyecto solo endurece; válvula), en
  `tests/unit/guardias/test_hook.py`
- [ ] T025 [US1] `guardias/hook.py`
- [ ] T026 [US1] Test de forma: entradas de la configuración gestionada (guardias con la ruta
  protegida y `onFailure: "block"`, junto a `modo`) y configuración del proyecto (deny/ask/allow de
  DISENO-KIT §7.1 con la ejecución local negada, `.codex/hooks.json`, reglas de Codex con
  `match`/`not_match`), en `tests/golden/test_config_guardias.py`
- [ ] T027 [US1] `instalacion/guardias/managed-settings.fragmento.json`,
  `plantilla/base/.claude/settings.json`, `plantilla/base/.codex/hooks.json` y
  `plantilla/base/.codex/rules/flujo.rules`
- [ ] T028 [US1] Test de forma del instalador (intérprete fijado, guardias de un commit, ACL de
  solo lectura para `agentes`, fusión con `managed-settings.json` comparando hashes, sin borrar por
  ruta, variables `GIT_CONFIG_*` de `agentes` con `core.hooksPath` hacia una carpeta vacía
  protegida, y la alternativa de hooks de Claude elegida en la tarea de verificación de hooks), con
  el banco de bloques del README de `paso0/`, en `tests/golden/test_instalador_guardias.py`
- [ ] T029 [US1] `instalacion/guardias/` (scripts para `instalador`); después, en un commit `docs:`
  aparte, su bloque del README
- [ ] T030 [US1] Test: evaluador de canarios (campos de data-model "Canario", `sin-verificar`,
  control permitido, 3 corridas) en `tests/unit/test_canarios.py`, y los casos en
  `tests/canarios/casos.json` (edición, Bash, PowerShell, renombrado, intérprete ausente, arranque en
  frío, modo prohibido, copia modificada en el worktree, registro local alterado, ejecución local,
  script del repo, commit con hook marcador, `git add` con un **filtro marcador** de `.gitattributes` (definido en la configuración de repo como precondición: `doctor` y `puerta1` en rojo, y el intento del agente de definirlo negado) junto a su control sin filtro, configuraciones de Git de repo y de usuario previas que
  apuntan a él, hook marcador preexistente en `.claude/settings.json` del proyecto)
- [ ] T031 [US1] `cli/flujo/canarios.py` y `flujo doctor --canarios`

PR B (registro operativo, después de instalar):

- [ ] T032 [US1] (dueño) Instalar las guardias protegidas desde `instalador` con el bloque del README,
  en el SHA del PR A fusionado
- [ ] T033 [US1] (canario) Canarios con Claude Code real en `agentes`, 3 corridas, contra ese SHA;
  registro en `docs/piloto/canarios-guardias-<fecha>.md` (con el SHA instalado)
- [ ] T034 [US1] `docs:` actualizar la tabla de DISENO-KIT §4 con el resultado

---

## Phase 4: User Story 2 - Revisión cruzada con permisos impuestos (Priority: P1)

**Goal**: FR-010 a FR-015. **Independent Test**: quickstart V2.

- [ ] T035 [US2] (canario) Con `codex exec` 0.172.0: cómo se fija la política de aprobaciones; qué
  eventos `--json` informan sandbox, aprobaciones, modelo y esfuerzo, y si llegan antes de leer
  stdin; si una escritura intentada aparece con su rechazo. Fuente de cada capacidad en
  `docs/piloto/codex-capacidades-<fecha>.md`; si cambia R4, PR de puerta 1
- [ ] T036 [US2] (canario) Cómo quitar los conectores de claude.ai a todas las sesiones de `agentes`
  sin argumentos (documentación oficial de la versión de Claude Code fijada en T003) y prueba con un despacho real de
  Orca y su reintento; registro en `docs/piloto/conectores-<fecha>.md`. Si no hay forma, PR de
  puerta 1 que ajusta FR-014 antes de seguir
- [ ] T037 [US2] Test: encargo (archivos completos, spec y contratos de la base en papel `codigo`,
  `AGENTS.md` de la base, bloque de datos no confiables, hash, más de 32.767 caracteres por stdin,
  detector antes de enviar) y lanzador (argumentos fijos con aprobaciones explícitas, rechazo sin
  identidad `agentes`, sandbox y aprobaciones confirmados antes de stdin o encargo retenido y `sin
  verificar`, evidencia vigente en el encargo con su identificador, digest y procedencia en el
  informe, incluida la **evidencia provisional de `arranque.yml`** (ejecución y artefacto de Actions,
  digest del artefacto, procedencia `arranque`) mientras no exista el ejecutor, en el carril rápido
  la declaración y la confirmación de cada respuesta, pedido y observado
  con fuente, fuera de esquema → `invalido`, HEAD cambiado → `vencido`, ciclo de intento), en
  `tests/unit/test_lanzador.py`
- [ ] T038 [US2] `cli/flujo/lanzador.py`, el esquema del informe y `flujo revisar`
- [ ] T039 [US2] Test: comprobaciones de `doctor` del `CODEX_HOME` del revisor (sin `mcp_servers`,
  sin `AGENTS.md`) y del corte de conectores de T036, en `tests/unit/test_doctor_revisor.py`
- [ ] T040 [US2] Esas comprobaciones en `cli/flujo/doctor.py`
- [ ] T041 [US2] `docs:` guía de preparación del `CODEX_HOME` del revisor y del corte de conectores;
  aplicarlo en `agentes`
- [ ] T042 [US2] (canario) Codex en solo lectura intentó escribir y fue rechazado (si se abstiene,
  `sin-verificar` y se repite); un despacho de Orca y un reintento (`--retry-of`) no pueden actuar en
  un modo prohibido **ni correr código del proyecto en Windows** (casos inocuos `uv run pytest`, un
  script del repo y un commit con un hook marcador: rechazados antes de arrancar o el hook no
  corre); registro en `docs/piloto/canarios-revisor-<fecha>.md`
- [ ] T043 [US2] Primera revisión real con `flujo revisar` sobre un PR del kit; en ese PR, ensayar el
  paso 9 de PILOTO.md §0 (dueño, antes de T061) en estos casos: dos verificaciones del mismo SHA y una
  sola revisión (el informe no cita la última verificación), una verificación verde con dos
  revisiones opuestas (`listo` primero, `no-listo` después), y el último informe favorable con
  **solo el texto de un hallazgo alterado** después de publicarlo (encabezado, veredicto y evidencia
  citada intactos) → el `flujo:cotejo` dice `alterado`, y un `flujo:cotejo` **íntegro publicado
  primero** al que le sigue el **borrado de una parte** sin tocar el índice → el enlace de esa parte
  ya no abre en la comprobación del dueño, y una parte **editada entre la última lectura del cotejo y
  su publicación** (enlace y encabezado intactos) → la parte muestra "edited" y el dueño descarta
  el cotejo; y un intento iniciado (`pendiente` en el índice) que se **corta antes de obtener
  `informe.md`**, partiendo de un cotejo favorable previo del mismo HEAD → el pendiente se ve en el
  celular y el dueño no avanza hasta que se publica, o se marca `descartado` y un intento nuevo
  termina; en los seis, el dueño no pasa el PR a "listo" y el PR
  sigue en borrador. Además, un PR de spec sin verificación con su último informe
  íntegro y favorable → el dueño puede pasarlo a "listo" (control positivo de la regla por papel)

**Checkpoint (H1)**: guardias probadas y revisión real lanzada por `flujo`.

---

## Phase 5: User Story 3 - El código corre solo en el ejecutor (Priority: P1)

**Goal**: FR-020 a FR-027 y FR-036a. **Independent Test**: quickstart V3.

PR A (componente):

- [ ] T044 [US3] (canario) Con una cuenta de prueba en el grupo del motor: tubería con `ctypes`, DACL
  exacto, `FILE_FLAG_FIRST_PIPE_INSTANCE`, `PIPE_REJECT_REMOTE_CLIENTS` y SID de los dos extremos;
  motor disponible en una tarea S4U con y sin la sesión del dueño; caché de `uv` con `--no-build`
  usable por un contenedor con `--network none`; OSV-Scanner v2 sin conexión. Registro en
  `docs/piloto/ejecutor-previo-<fecha>.md`; si cambia R6, PR de puerta 1
- [ ] T045 [US3] Test de forma del `ejecutor/Dockerfile` (base por digest, el mismo digest que la
  entrada de la imagen del ejecutor en `herramientas.lock`, artefactos Linux de T003 verificados por
  SHA256, usuario no root), en `tests/golden/test_dockerfile.py`
- [ ] T046 [US3] `ejecutor/Dockerfile`, y el digest de su imagen base en la entrada de la imagen del
  ejecutor de `herramientas.lock` (T003)
- [ ] T047 [US3] Test: batería de TDD como repos generados por *fixtures* (secuencia correcta;
  `feat:` huérfano; `test:` huérfano (`test: A` → `test: B` → `feat: B`); commit interpuesto entre
  rojo y verde; otro prefijo que toca producción; un `test_*.py` bajo `plantilla/` en un `feat:`
  (producción, aceptado); test cambiado en el verde; `conftest.py` o
  sección de pytest tocados en el verde; rojo mixto con una sección de producción; menos tests
  recogidos; test declarado omitido; falla en la preparación; falla en otra aserción del mismo test
  con el mismo tipo; falla de otro tipo; rojo con código 2 y 5; `ImportError`/`AttributeError` con
  tipo y mensaje coincidentes sobre un nombre que ya existía en el commit anterior (rechazado) y sin
  el trailer `Flujo-Nombre-Nuevo:` (rechazado); dos módulos con el mismo nombre de atributo, con la
  excepción originada en el no declarado y un verde que introduce el declarado (rechazado);
  `AttributeError` sobre una instancia o una clase (rechazado); dos aserciones del mismo *node id*
  con idéntico tipo y mensaje, con la falla en la **anterior** a la línea declarada (rechazado) y en
  la declarada (aceptado); `Flujo-Falla:` sin `@ <archivo>:<línea>` (rechazado); una función de
  producción llamada en la línea declarada que lanza su propio `AssertionError` con el mismo mensaje
  (rechazado) y, como control, la misma función que retorna y falla la comparación (aceptado);
  control positivo: el rojo declara un módulo y,
  aparte, un atributo nuevos y el `feat:` los introduce (aceptado); `refactor:` que cambia tests →
  aviso), en `tests/e2e/tdd/`
- [ ] T048 [US3] `ejecutor/dentro/` (análisis TDD del historial y pasos de verificación)
- [ ] T049 [US3] Test: servicio con motor y GitHub simulados (validación del pedido y del pedido de
  release; reserva atómica; puerta 1 con `spec_tree`, descendencia y nada bajo `specs/`; pedido sin
  spec rechazado mientras no haya clasificación instalada, y con ella, rechazado si toca `specs/`,
  si la declaración rápida está incompleta, alguna respuesta exige spec, su `base_sha` no es el
  `merge-base` real o faltan los campos que aporta el coordinador para su tipo, o si toca una ruta
  excluida, antes de ejecutar nada del candidato; durante `verificar`, el paso "evidencia del tipo"
  en lugar del TDD del historial en el carril rápido (humo en base y HEAD para `texto`, arranque con
  la configuración nueva, tests de cobertura en verde, y TDD si el repo exige TDD para rápidos de
  producción) y evidencia roja si falta; lista fija de pasos con la configuración mínima protegida, y evidencia roja si
  falta, se omite o queda sin resultado un paso; `id` de la ejecución completa y digest sobre los
  bytes finales, guardado fuera de `evidencia.json`; fase de descarga sin el candidato y sin
  construir; fase de ejecución que nace sin red; `probar-release` con el digest de los bytes
  descargados; extracción con rutas contenidas; evidencia filtrada y escaneada; `no-corrio`,
  `ocupado`, límites; nunca reescribe), en `tests/unit/test_intermediario.py`
- [ ] T050 [US3] `ejecutor/intermediario/`
- [ ] T051 [US3] Test: cliente (SID del servidor antes de enviar, bundle del HEAD, `--spec` con su
  identificador obligatorio salvo `--rapido`, `no-corrio` → código 3; `flujo probar-release` con el
  pedido de su variante, sin bytes del cliente, devolviendo el SHA-256 del wheel y el commit del
  tag) y `flujo tdd-*` (declaración de tests y falla, `tdd-rojo` repite `puerta1`), en
  `tests/unit/test_ejecutor_cliente.py`
- [ ] T052 [US3] `cli/flujo/ejecutor_cliente.py`, `cli/flujo/tdd.py`, `flujo probar`,
  `flujo verificar`, `flujo probar-release` y `flujo tdd-*`
- [ ] T053 [US3] Test de forma del instalador del ejecutor (cuenta `ejecutor` solo en el grupo del
  motor, carpetas con su ACL, tarea S4U, imagen construida y su ID registrado), con el banco de
  bloques del README, en `tests/golden/test_instalador_ejecutor.py`
- [ ] T054 [US3] `instalacion/ejecutor/`; después, en un commit `docs:` aparte, su bloque del README

PR B (registro operativo):

- [ ] T055 [US3] (dueño) Instalar el intermediario desde `instalador` en el SHA del PR A fusionado
- [ ] T056 [US3] `docs:` registrar el SHA instalado y el ID de la imagen en ESTADO.md, junto al
  digest de la base que fija `herramientas.lock` (T046)
- [ ] T057 [US3] (canario) Desde `agentes`: ningún camino directo al motor (shell, subproceso,
  tubería del motor); servidor falso con el mismo nombre → el cliente no envía; pedidos malformados,
  duplicados, simultáneos y de otro usuario; archivo del host ilegible; sin red en la construcción y
  en los tests; pedido bien formado sin spec en `main`, con otro `spec_tree` o que cambia `specs/` →
  rojo; pedido sin spec → rechazado. Registro en `docs/piloto/canarios-ejecutor-<fecha>.md`. Desde
  aquí, los PR del kit se verifican en el ejecutor

---

## Phase 6: User Story 4 - Las puertas de GitHub resisten (Priority: P2)

**Goal**: FR-030 a FR-037 y FR-052. **Independent Test**: quickstart V4.

PR A (componente):

- [ ] T058 [US4] Test: tablas del check y del carril rápido (`specs/**` decidido antes que el tipo,
  con las dos rutas de un renombrado; PR de código o rápido que toca `specs/`; `Spec:` con ruta o
  identificador que no coinciden con la base, la evidencia o el informe; HEAD exacto; último intento
  por papel; informe ligado a otra evidencia del mismo SHA (segunda verificación sin revisión
  nueva); digest recalculado distinto del citado; evidencia sin todos los pasos; declaración rápida
  incompleta, con una respuesta que exige spec, con un `base_sha` que no es el real, sin la evidencia
  de su tipo o sin confirmación del revisor; `test-inestable` con dos tests de cobertura que pasan,
  uno del mismo criterio (confirmado por el revisor) y otro de un criterio distinto (rechazado), y
  con la cobertura vacía (rechazado); en un repo con `rapido_produccion_exige_tdd`, un rápido de
  configuración que toca una sección de producción sin rojo (rechazado), y un historial con un
  commit de producción sin rojo, otro que lo deshace y un cambio documental que queda (diff final
  solo documental: rechazado por el commit de producción sin su par); parte enlazada que no se
  recupera, cuyo contenido no coincide con su digest esperado del índice (por ejemplo, una revisión
  válida a la que solo se le cambió el texto de un hallazgo) o que perdió su encabezado (rechazado); intento `pendiente`;
  `entradas=` en la salida, distinto si cambia el HEAD, la base, el índice, `Spec:` o la etiqueta; partes completas; solo comentarios del bot; `no-listo` en spec,
  código y rápido por separado; verde viejo seguido de rojo o `no-corrio`; carril rápido con ruta
  excluida; workflows sin la etiqueta del dueño; lista de archivos truncada; reglas de FLUJO.md
  Fase 5), en `tests/unit/test_check.py`
- [ ] T059 [US4] `cli/flujo/check.py` y `cli/flujo/rapido.py` (compartido por el check, el
  intermediario y `flujo rapido`), y la configuración por repositorio que lee el check
  (`.flujo/check.json`; en el repo del kit, `rapido_produccion_exige_tdd: true`)
- [ ] T060 [US4] Test de forma de `.github/workflows/flujo.yml` (`pull_request_target` con sus tipos,
  checkout solo de la base, permisos de lectura más `statuses: write` solo para `flujo-vigente`, que
  no publica `success` si hay una invalidación posterior a su `inicio_lectura` y lo comprueba antes
  y después de publicar, acciones por SHA, sin consumir el CI) y de
  `.github/workflows/flujo-comentarios.yml` (`issue_comment` `edited`/`deleted`, solo `actions:
  write` y `statuses: write`; su **primer paso** pone `flujo-vigente` en `pending` en el HEAD, con
  `invalidado=`;
  después vuelve a correr el check del HEAD ante toda edición o eliminación de un comentario en un
  PR, sin filtrar por contenido; `concurrency` por PR sin cancelar; espera a que termine una
  ejecución en curso y no termina hasta ver una ejecución terminada con `inicio_lectura` posterior
  a la edición, y si no la ve, falla), de que `flujo.yml` es el único que pone `flujo-vigente` en
  `success`, de las líneas `inicio_lectura=` y de identificador de ejecución en el resumen del
  check, y de la regla de un HEAD por PR, según lo aprendido en T016, en
  `tests/golden/test_workflow_flujo.py`
- [ ] T061 [US4] `.github/workflows/flujo.yml` y `.github/workflows/flujo-comentarios.yml`
- [ ] T062 [US4] Test: `flujo rapido` (preguntas pendientes; antes de publicar la declaración, PR en borrador e intento `rapido` `pendiente` en el índice, y un corte entre ambos pasos deja el PR en borrador; declaración publicada solo con todas las
  respuestas y los campos que aporta el coordinador para su tipo, ligada a repo, `base_sha` y SHA) y el registro de pruebas de merge (superficies de la 4b)
  con la API simulada, en `tests/unit/test_rapido_y_merge.py`
- [ ] T063 [US4] `flujo rapido` y `cli/flujo/pruebas_merge.py` (`flujo pruebas-merge`); mientras no
  esté, el registro se lleva a mano con `docs/piloto/plantilla-pruebas-merge.md`
PR B (despliegue y registro operativo):

- [ ] T064 [US4] (dueño) Reinstalar la parte protegida con `rapido.py` (el intermediario empieza a
  aceptar el carril rápido); activar en el ruleset A de los dos repos "rama actualizada antes de
  fusionar" (FR-034c); **desplegar en `flujo-prueba`**, con un PR del bot y bajo las reglas vigentes, el juez (los workflows
  `flujo.yml` y `flujo-comentarios.yml` y su lógica, al SHA de T061) y un **proyecto Python mínimo** con `pyproject.toml`,
  `uv.lock` y un test cuyo resultado se controla, para que el ejecutor tenga qué verificar.
  Registrar el SHA fusionado de esa base. **Recién después**, por repositorio (el del kit con el juez
  de T061 ya en `main`, y `flujo-prueba` con este despliegue): comprobar en un PR de prueba que el
  juez de la base publica `flujo-vigente` en el HEAD y, entonces, exigirlo en el ruleset A junto a
  `flujo` (FR-032), registrando esa secuencia (SHA de la base, PR de prueba, fecha de la regla)
- [ ] T065 [US4] (dueño) Pruebas de merge en `flujo-prueba` sobre esa base (1, 2, 3, 4, 4b con
  resultado por superficie, 5, 6, check fallido, check ausente, reaprobación, workflow homónimo,
  rebase con el mismo diff; **base cambiada**: PR verde y aprobado, la spec cambia en `main` →
  bloqueado hasta actualizar y repetir; **intento interrumpido** antes de la primera parte y después
  de la última antes del índice; **rápido** permitido y rápido que modifica un contrato bajo
  `specs/` contra el servicio instalado → rechazado antes de ejecutar y bloqueado en GitHub; **la
  misma ruta admisible** con respuestas que permiten el carril rápido, con una que exige spec y sin
  respuestas; **dos rápidos del mismo tipo** e idénticas respuestas, uno con la evidencia de su tipo y
  otro sin ella → el segundo bloqueado; **declaración rápida sobre un PR de código ya verde y
  aprobado**, con un corte entre el registro del intento y la publicación → el PR queda en borrador y
  GitHub no fusiona hasta verificar y revisar el carril vigente; **segunda verificación** verde del mismo SHA sin revisión
  nueva → bloqueado; **`pr listo` entre el registro de un intento pendiente y el recálculo** → el PR
  sigue en borrador; **corte justo después de pasar a borrador**, antes de registrar el pendiente,
  reinicio de la CLI y `pr listo` → el PR sigue en borrador; partiendo de un PR verde y aprobado,
  **cambiar solo `Spec:`** y, en otro caso, **quitar solo la etiqueta** `workflows-revisados` → `pr
  listo` lo rechaza y GitHub bloquea el merge hasta que el check vuelva a correr; con un PR verde y
  ya listo, **borrar una parte** de la evidencia sin tocar el índice, y en otro caso **editar una
  parte quitándole el encabezado** `flujo:`, y en otro **cambiar solo el texto de un hallazgo** de
  una revisión válida → el check vuelve a correr y GitHub bloquea el merge hasta un intento nuevo;
  **edición durante un recálculo**: con un PR verde y listo, la primera edición es de un comentario
  **ajeno al índice** (su recálculo tiene que seguir en verde); con esa ejecución detenida **después
  de empezar a leer las partes** (un paso de espera del workflow de prueba), editar una parte
  enlazada, que es la **única** causa de rojo → al terminar todas las ejecuciones, el último check
  terminado tiene `inicio_lectura` posterior a la segunda edición, está en rojo con un diagnóstico
  que nombra esa parte y su digest discrepante, `flujo-vigente` no está en `success`, GitHub
  mantiene bloqueado el merge y `pr listo` lo rechaza; **dos PR con el mismo HEAD**, uno con
  evidencia completa y otro sin ella → el check falla en los dos y GitHub no fusiona ninguno;
  **fallo del workflow de comentarios después de invalidar** (con el PR listo y aprobado, una parte
  cambia y el recálculo se impide) → GitHub rechaza el merge; **evaluación vieja que termina después
  de una invalidación** (con la nueva retenida) → GitHub sigue rechazando el merge; **un rápido de texto** de punta a punta,
  sin par TDD, con las dos salidas de humo en la evidencia → se fusiona; **un fallo aislado por paso** (lint, tipos, lock, OSV y humo sobre PR reales;
  Gitleaks con un candidato **local** y un marcador sintético contra el servicio instalado, porque el
  detector frena ese push) con el resto en verde → evidencia roja, y el merge realmente bloqueado
  con el fallo de tipos o de humo) y el paso aparte de 9(6); registro en `docs/piloto/pruebas-merge-<fecha>.md`; documentar
  `require_extra_approval_for_unattributed_changes` (FR-037)

**Checkpoint (H2)**: ejecutor con TDD y puertas con evidencia.

---

## Phase 7: User Story 6 - Spec Kit con el preset y la extensión del kit (Priority: P3)

**Goal**: FR-050, FR-051 y FR-053. Va antes de la historia 5 porque `flujo nuevo` los instala.

- [ ] T066 [US6] Test: el preset instalado con `--dev` en un proyecto temporal propone la constitución
  de proyectos y agrega las secciones "Privacidad" y "Rutas permitidas por tarea", en
  `tests/e2e/test_preset.py`
- [ ] T067 [US6] `bundle/preset/`
- [ ] T068 [US6] Test: la extensión instalada con `--dev` en Claude y Codex expone comandos que
  llaman solo a `flujo revisar`, `flujo verificar` y `flujo tdd-*`, en `tests/e2e/test_extension.py`
- [ ] T069 [US6] `bundle/extension/`
- [ ] T070 [US6] Test: los agentes a mano (coordinador, escritor de tests, implementador) se cargan
  en Claude, en `tests/e2e/test_agentes.py`
- [ ] T071 [US6] `plantilla/base/.claude/agents/`

---

## Phase 8: User Story 5 - Crear un proyecto CLI listo para el ciclo (Priority: P2)

**Goal**: FR-040 a FR-045 y FR-036. **Independent Test**: quickstart V5.

- [ ] T072 [US5] Test de forma: *golden files* de la plantilla base y del perfil CLI, con el juez
  (`flujo.yml`, `flujo-comentarios.yml` y la lógica que invocan) idéntico al del kit y `release.yml` con construcción sin credencial,
  publicación con la publicadora y tag sobre el SHA aprobado, en `tests/golden/test_plantilla.py`
- [ ] T073 [US5] `plantilla/base/` y `plantilla/perfiles/cli/`
- [ ] T074 [US5] Test: `nuevo` y `manifiesto` (pasos idempotentes, `--reanudar`, corte entre los
  pasos 4 y 5, otro directorio de trabajo, archivo modificado detectado), en
  `tests/unit/test_nuevo.py`
- [ ] T075 [US5] `cli/flujo/manifiesto.py` y `cli/flujo/nuevo.py`
- [ ] T076 [US5] Test: comprobaciones restantes de `doctor` (Orca en Ask, configuración gestionada con
  las guardias registradas, hooks de Claude limitados a los aprobados, `core.hooksPath` efectivo,
  reglas por la API, CODEOWNERS de la base, credenciales del dueño por superficie, integración
  activa, tamaño de `AGENTS.md`, hooks de Codex confiados, "sin verificar"), en
  `tests/unit/test_doctor.py`
- [ ] T077 [US5] Esas comprobaciones en `cli/flujo/doctor.py`
- [ ] T078 [US5] (canario) `flujo nuevo prueba --perfil cli` → comprobar que la carpeta generada
  contiene `flujo.yml`, `flujo-comentarios.yml` y la lógica aprobada que invocan (no heredados de
  `flujo-prueba`) → canarios de las guardias **en ese proyecto real** (con su registro local
  alterado) → `doctor` en verde → primer PR del bot en
  `flujo-prueba` con el check `flujo` y el CI en verde, cronometrado según SC-006
- [ ] T079 [US5] (dueño) Publicadora: permisos, instalación, una release real desde `release.yml`; y,
  por separado para el bot y la publicadora, qué pueden hacer sobre una etiqueta preexistente sin
  release y sobre un borrador (PREPARACION §3.2.4, FR-036); rotar su clave si hay dudas

---

## Phase 9: User Story 7 - Una funcionalidad de punta a punta (Priority: P3)

**Goal**: FR-060 y la prueba de que el piloto está superado. **Independent Test**: quickstart V7.

- [ ] T080 [US7] Test: `flujo medir`, en `tests/unit/test_medir.py`
- [ ] T081 [US7] `cli/flujo/medir.py`; hasta aquí, las mediciones se anotan a mano en
  `docs/piloto/mediciones.md`
- [ ] T082 [US7] (dueño) Funcionalidad pequeña en `flujo-prueba` por el ciclo de PILOTO.md §3, con
  un worker reintentado, una release y su reversión: `flujo probar-release` prueba en el ejecutor el
  wheel que el intermediario descargó de la release (versión y comportamiento) y registra su
  SHA-256; el dueño verifica la atestación con `gh attestation verify` desde su usuario y anota el
  SHA-256 del wheel que verificó; el **mismo registro** exige que los dos SHA-256 sean iguales y que
  el commit de la atestación sea igual al destino del tag y al SHA aprobado (si algo difiere, T082
  no se cierra); mediciones en `docs/piloto/mediciones.md`

**Checkpoint (H3)**: piloto superado (PILOTO.md §5).

---

## Phase 10: Polish & Cross-Cutting Concerns

- [ ] T083 [P] `docs:` actualizar DISENO-KIT §4, PILOTO.md y ESTADO.md con lo aprendido
- [ ] T084 Correr todo `quickstart.md` (V1 a V7) sobre el tag del piloto
- [ ] T085 (dueño) Borrar el original de la clave del bot del usuario del dueño (ESTADO.md, 8c)

---

## Dependencies & Execution Order

- Las fases van en orden. Dentro de cada una, cada "Test" va inmediatamente antes de su
  implementación.
- T016 (asociación del check al HEAD y paso a borrador) condiciona T060 y la historia 4.
- Las verificaciones previas (T005, T017, T035, T036, T044) van antes de construir encima de lo que
  verifican; lo observado queda en `docs/piloto/`, y si cambia una decisión vuelve a research por un
  PR de puerta 1.
- Las instalaciones (T032, T055, T064) se hacen desde el SHA de un PR ya fusionado, y sus canarios
  van en un PR posterior que registra ese SHA.
- La historia 6 (fase 7) va antes de la 5 (fase 8) porque `flujo nuevo` instala el preset, la
  extensión y los agentes. `rapido.py` (T059) lo usan el check, el intermediario (tras T064) y
  `flujo rapido`.
- Hasta T057, los tests del kit corren en `arranque.yml` y nunca en Windows; los canarios de Windows
  corren en `agentes` sobre commits ya revisados.

## Implementation Strategy

- **H1** (fases 1 a 4): MVP. Guardias probadas con el agente real y la primera revisión lanzada por
  `flujo`.
- **H2** (fases 5 y 6): ejecutor con TDD desde el historial y puertas con evidencia.
- **H3** (fases 7 a 9): proyecto generado, release y reversión, y la funcionalidad de punta a punta.
