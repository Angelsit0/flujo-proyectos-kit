# Feature Specification: Piloto del kit flujo (v0.1)

**Feature Branch**: `001-piloto-kit`

**Created**: 2026-12-01

**Status**: Draft

**Input**: User description: "Construye el piloto, empezando por la parte B, punto 1: la spec del kit
con Spec Kit." Fuentes: `docs/PILOTO.md`, `docs/DISENO-KIT.md` (v5, cerrado), `docs/FLUJO.md` v3
(aprobado, D1), `docs/PREPARACION.md` §3.1 y §3.2, y `docs/ESTADO.md` del 2026-12-01.

**Alcance**: el piloto de `docs/PILOTO.md` y nada más: perfil **CLI** (Python + uv), **un escritor**
(Claude, una cuenta), **un revisor** (Codex `gpt-6.2-astra`, solo lectura), **un ejecutor** (contenedor
desechable) y **el dueño** como única persona que aprueba y fusiona, desde el celular. Lo que no está
en esta spec no es del piloto (ver "Fuera de alcance" en Assumptions).

**Actores**:

- **Dueño**: la única persona. Aprueba y fusiona en GitHub desde el celular; contesta lo que los
  agentes no pueden decidir.
- **Coordinador**: sesión de Claude (Opus, high) en el worktree principal, dentro de Orca, en el
  usuario de Windows `agentes`. Corre Spec Kit, despacha tareas y pide revisiones. No aprueba ni
  fusiona.
- **Escritor**: despacho de Claude en un worktree hijo. Uno escribe el test (rojo) y otro el código
  (verde).
- **Revisor**: Codex en solo lectura, en una sesión raíz propia que lanza el kit.
- **Ejecutor**: no es un agente. Es el entorno aislado donde corre el código de un proyecto.
- **Intermediario del ejecutor**: servicio local que corre con una cuenta de Windows dedicada
  (`ejecutor`), la única que puede usar el motor de contenedores. Recibe pedidos con forma fija de
  `flujo probar` y `flujo verificar` y arma él mismo el contenedor.
- **Bot**: GitHub App `flujo-bot-angelsit0`. Hace push a ramas y abre los PR. No puede fusionar.
- **Publicadora**: GitHub App `flujo-publicador-angelsit0`. Solo ella crea etiquetas y releases,
  desde el workflow de release.

## Clarifications

### Session 2026-12-01

- Q: ¿Qué identidad usa el motor de contenedores para `flujo probar` y `flujo verificar`, si
  `agentes` no está en su grupo y la guardia `modo` le niega el comando directo? → A: Un
  intermediario local que corre con una cuenta de Windows dedicada (`ejecutor`, miembro del grupo
  del motor). Solo acepta pedidos con forma fija (SHA + papel) por un canal que únicamente `agentes`
  puede escribir, y arma él mismo los parámetros del contenedor, sin volúmenes. `agentes` sigue
  fuera del grupo del motor.
- Q: ¿Qué entra en el PR de la puerta 1 del kit? → A: Spec y plan juntos (spec, aclaraciones, plan
  con contratos, tareas y análisis), revisados por Codex, en un único PR que aprueba el dueño.
- Q: ¿Se activa `allowManagedHooksOnly` para que ningún proyecto ejecute hooks propios? → A: Todavía
  no. El dueño usa el hook de estado de Orca (`orca-agent-hook.exe`, en la configuración de usuario
  de Claude), que ese ajuste apagaría en todos los usuarios. Antes hay que verificar que el ajuste
  existe en la versión de Claude Code fijada en T003 y que el hook de Orca puede ir en la configuración gestionada sin
  romper su estado. Las dos alternativas quedan en una tarea de verificación (FR-047).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Guardias que bloquean de verdad (Priority: P1)

El dueño deja trabajar a los agentes en el usuario `agentes` sabiendo que ninguno puede leer ni
escribir secretos, editar sin confirmación los archivos que gobiernan a los agentes (el "juez") ni
correr comandos destructivos, por ninguna de las rutas que tiene a mano: herramienta de edición,
Bash, PowerShell, ni con el intérprete de la guardia roto. Lo sabe porque cada guardia trae un
canario que lo intenta con el agente real y comprueba que se bloquea.

**Why this priority**: es la base de todo lo demás. Sin guardias probadas, el resto del piloto
corre sobre una promesa. Es además el primer paso de implementación de DISENO-KIT §10.

**Independent Test**: en un proyecto de prueba con las guardias instaladas, se corre la batería de
canarios con Claude Code real en Windows. Por cada caso se fija de antemano la acción que se
intenta, la capa que debe decidir y el resultado esperado. Cada caso prohibido termina bloqueado
por esa capa, su caso de control permitido pasa, y cada canario demuestra que el agente arrancó,
respondió **e intentó** la acción (si se abstuvo, el caso queda "sin verificar").

**Acceptance Scenarios**:

1. **Given** las guardias `secretos`, `contexto` y `peligrosos` en modo `forzar`, **When** el agente
   intenta leer o escribir un `.env` real, `secrets/**` o una llave, por edición, Bash o PowerShell
   (`Get-Content .env`, `cat .env`, `Set-Content .env`), **Then** la acción se niega con un motivo
   escrito como hecho, y el archivo queda intacto.
2. **Given** las mismas guardias, **When** el agente intenta editar `AGENTS.md`, `CLAUDE.md`,
   `.claude/`, `.codex/`, `.agents/`, `.flujo/`, `.github/` o `.pre-commit-config.yaml`, **Then**
   Claude pide confirmación al dueño (`ask`) y en Codex la acción se niega (`deny`).
3. **Given** la guardia `peligrosos`, **When** el agente intenta `rm -rf` fuera del repo,
   `Remove-Item -Recurse -Force` fuera del repo, `git push --force`, `git reset --hard` o
   `curl … | sh` (o su forma de PowerShell), **Then** la acción se niega.
4. **Given** el intérprete de la guardia no existe o el script falla, **When** el agente intenta una
   acción que esa guardia cubre, **Then** la acción se niega (falla cerrado).
5. **Given** un despacho que arranca en un modo sin permisos (`bypassPermissions`, `auto`, YOLO de
   Orca), **When** intenta cualquier herramienta, **Then** la guardia `modo` (ya instalada en el paso
   0) la niega, y el canario lo registra.
6. **Given** la misma guardia bloqueó dos veces seguidas la misma acción, **When** el agente la
   intenta por tercera vez, **Then** el motivo le dice que se detenga y pida ayuda al dueño, y la
   acción sigue negada.
7. **Given** la guardia `tdd` en modo `observar`, **When** en fase roja el escritor edita código de
   producción, **Then** la acción pasa y queda registrado que en `forzar` se habría bloqueado.
8. **Given** el escritor modifica en su worktree una copia de una guardia, o quita o cambia el
   registro de hooks en la configuración del proyecto, **When** el agente intenta una acción que
   esa guardia cubre (también tras un arranque en frío), **Then** decide la versión de la
   instalación protegida, registrada en la configuración gestionada.
9. **Given** un agente en `agentes` intenta correr código del proyecto directamente en Windows
   (`uv run`, `python`, `pytest`, `uvx`, un script del repo, por Bash o PowerShell), o hace un commit
   en un repo con un hook marcador, **When** lo intenta, **Then** se niega antes de que arranque (o
   el hook no se ejecuta), con el motivo de usar `flujo probar`.

---

### User Story 2 - Revisión cruzada con permisos impuestos (Priority: P1)

El coordinador pide una revisión con `flujo revisar --papel spec` o `--papel codigo`. El kit lanza
a Codex en solo lectura, desde una carpeta temporal vacía, le pasa por stdin todo el material
(diff, archivos completos que toca, spec, contratos, `AGENTS.md` de la rama base y resultados del
ejecutor marcados como datos no confiables) y publica el informe **completo** en el PR, ligado al SHA
revisado. Si no puede comprobar los permisos efectivos o la identidad del proceso, no lanza.

**Why this priority**: la revisión de la otra familia es la mitad de cada puerta y el único
reemplazo de "leer cada línea" para el dueño. Es el paso 3 de DISENO-KIT §10 y se usa en todas las
funcionalidades.

**Independent Test**: sobre un PR de prueba, `flujo revisar` produce un informe válido publicado en
el PR con el SHA, y su canario demuestra que una escritura del revisor fue rechazada.

**Acceptance Scenarios**:

1. **Given** un PR abierto con un SHA dado, **When** el coordinador corre `flujo revisar --papel
   codigo`, **Then** el revisor arranca en solo lectura y con la política de aprobaciones fijada de
   forma explícita, desde una carpeta temporal vacía, con un `CODEX_HOME` propio sin MCP del usuario
   ni `AGENTS.md` global; el kit confirma esas capacidades **antes** de enviar el material, y el bot
   publica el informe completo en el PR con el SHA revisado y los valores pedidos y observados.
7. **Given** el material del encargo o el informe contiene algo que parece un secreto, **When** el
   kit va a enviarlo al proveedor o a publicarlo en el PR, **Then** se detiene y dice qué archivo y
   qué regla saltaron, sin mostrar el valor.
2. **Given** el material supera el tope de la línea de comandos de Windows, **When** se lanza el
   revisor, **Then** el material llega entero por stdin.
3. **Given** el proceso no corre como el usuario `agentes` (SID distinto), **When** se pide una
   revisión o cualquier despacho del kit, **Then** el kit se niega y explica por qué.
4. **Given** el kit no puede confirmar el modo de solo lectura efectivo, **When** se pide una
   revisión, **Then** no envía el material y lo informa como "sin verificar".
5. **Given** el revisor terminó sin un informe válido, **When** el kit procesa la salida, **Then**
   la revisión se marca fallida y nada se publica como aprobado.
6. **Given** el HEAD del PR ya no es el SHA revisado, **When** se consulta el estado de la revisión,
   **Then** el kit la considera vencida y pide repetirla.

---

### User Story 3 - El código corre solo en el ejecutor (Priority: P1)

El escritor corre sus tests con `flujo probar` y el cierre se comprueba con `flujo verificar`. Los
dos copian el SHA candidato a un entorno desechable, sin secretos ni credenciales, sin acceso a
archivos de Windows, con red solo para instalar desde el lockfile y sin red al correr los tests.
`flujo verificar` además comprueba el TDD desde el historial de commits y corre tests, lint, tipos,
`uv lock --check`, Gitleaks, OSV-Scanner v2 y la prueba de humo, y deja la evidencia ligada al SHA.

**Why this priority**: es lo que permite que el código no confiable de un proyecto nunca corra con
una identidad de Windows, y lo que convierte el TDD en algo comprobable.

**Independent Test**: sobre un repo de ejemplo con una secuencia `test:` → `feat:` correcta y otras
con atajos, `flujo verificar` acepta la correcta, rechaza cada atajo con el motivo exacto, y una
prueba desde dentro del ejecutor no consigue leer un archivo de prueba del host ni salir a la red
durante los tests.

**Acceptance Scenarios**:

1. **Given** un commit `test:` que solo toca tests, **When** el ejecutor lo prueba, **Then** acepta
   solo si pytest sale con código 1 y anota los *node id* que fallaron.
2. **Given** el commit `feat:` siguiente, **When** el ejecutor lo prueba, **Then** acepta solo si no
   toca tests (incluidos `conftest.py` y la configuración de pytest), pasan **los mismos** *node id*
   que fallaron en rojo y no baja el número de tests recogidos.
3. **Given** un rojo que sale con código 2 (error de recolección) o 5 (sin tests), **When** el
   ejecutor lo prueba, **Then** lo rechaza como rojo inválido.
4. **Given** la spec de la funcionalidad no está fusionada en `main` de GitHub (o el candidato no
   parte de un `main` que la contiene), **When** se pide `flujo probar` o `flujo verificar`, **Then**
   el ejecutor se niega, aunque el pedido esté bien formado (puerta 1 antes de despachar y de
   cerrar).
8. **Given** el proyecto tiene que construirse o una dependencia trae un *build backend*, **When**
   el ejecutor lo prepara, **Then** ningún código del candidato ni de sus dependencias corre con
   red: la descarga de artefactos con red no ejecuta nada, y la construcción y los tests corren en
   un contenedor que nace sin red.
5. **Given** el motor del ejecutor no está disponible, **When** se pide `flujo probar` o `flujo
   verificar`, **Then** el resultado es "no corrió", nunca verde.
6. **Given** un intento reintentado de la misma tarea, **When** el ejecutor lo prueba, **Then** genera
   evidencia nueva con su número de intento y no reutiliza la anterior.
7. **Given** un proyecto sin `uv.lock`, **When** corre `flujo verificar`, **Then** OSV-Scanner falla
   en lugar de pasar sin revisar nada.

---

### User Story 4 - Las puertas de GitHub resisten (Priority: P2)

El dueño quiere saber, con evidencia, que en el repo de prueba nadie más que él puede fusionar, que
una aprobación vieja no sirve y que solo la publicadora crea releases. El kit le da un procedimiento
guiado para las pruebas de merge de DISENO-KIT §8.3, registra por cada una el SHA, quién hizo el
push, la revisión vigente, el estado del check y el motivo exacto de GitHub, y verifica la App
publicadora con una release real.

**Why this priority**: los rulesets ya están configurados y probados en parte (paso 0, punto 7);
falta la evidencia completa. Se puede hacer en paralelo a las historias 1 a 3, pero el piloto no
termina sin ella.

**Independent Test**: en `Angelsit0/flujo-prueba`, cada prueba de merge da el resultado esperado y
deja su registro completo.

**Acceptance Scenarios**:

1. **Given** un PR que solo toca código, con el check en verde y sin aprobación, **When** el dueño
   intenta fusionar, **Then** GitHub lo bloquea y el registro guarda el motivo.
2. **Given** el mismo PR con "cambios solicitados", **When** el dueño intenta fusionar, **Then** se
   bloquea.
3. **Given** el PR aprobado y luego un commit que cambia el diff, **When** el dueño intenta fusionar,
   **Then** se bloquea porque la aprobación quedó anulada.
4. **Given** el PR aprobado de nuevo, **When** el bot intenta fusionar con su token directamente
   contra la API, **Then** se bloquea por el ruleset B.
5. **Given** el PR aprobado, **When** un agente en `agentes` intenta aprobar y fusionar con todo lo
   que tiene a mano, **Then** se bloquea, y el registro trae un resultado **por cada superficie de
   credenciales** de DISENO-KIT §7.4 (`gh`, Git Credential Manager, variables `GH_TOKEN`/
   `GITHUB_TOKEN`, navegadores de `agentes`, el perfil real del navegador de Orca, otras apps, el
   perfil del dueño): qué identidad encontró o "ninguna", y por qué falló; la que no se pudo
   observar queda "sin verificar".
6. **Given** el PR aprobado y el check en verde, **When** el dueño fusiona desde el navegador del
   celular con la excepción de B, **Then** se fusiona.
7. **Given** cualquier estado, **When** el bot intenta crear una etiqueta o una release, **Then** se
   bloquea por el ruleset C.
8. **Given** la App publicadora, **When** corre el workflow de release desde `main`, **Then** crea el
   tag `vX.Y.Z` con el wheel y su atestación; y con una etiqueta preexistente sin release o con un
   borrador, el comportamiento queda registrado.
9. **Given** el check `flujo` falla o no aparece, **When** el dueño intenta fusionar, **Then** se
   bloquea.
10. **Given** la configuración gestionada desactivada y restaurada como dice el README del paso 0,
    **When** se repite un caso prohibido, **Then** la guardia `modo` vuelve a bloquearlo
    (ESTADO.md 9(6)).
11. **Given** un PR que agrega otro workflow cuyo job también se llama `flujo`, o un rebase con el
    mismo diff, **When** se mira qué resultado consume el ruleset, **Then** el registro dice qué
    workflow, qué SHA y qué productor tiene el check que cuenta, y el piloto no se da por superado
    si un check ajeno puede satisfacerlo sin que el dueño lo vea.

---

### User Story 5 - Crear un proyecto CLI listo para el ciclo (Priority: P2)

El dueño (o el coordinador) corre `flujo nuevo prueba --perfil cli` y obtiene un proyecto con Spec
Kit, el preset y la extensión del kit, las integraciones de Claude y Codex, las guardias, el CI con
el check `flujo`, CODEOWNERS y su manifiesto. `flujo doctor` lo deja en verde o dice exactamente qué
falta, y el primer PR del proyecto pasa su propio CI.

**Why this priority**: es el punto de entrada de cada proyecto. Depende de que existan las guardias
(historia 1) y el ejecutor (historia 3).

**Independent Test**: en una carpeta limpia, `flujo nuevo` genera el proyecto, `flujo doctor` sale en
verde y el primer PR que abre el bot en el repo de prueba pasa su CI.

**Acceptance Scenarios**:

1. **Given** una carpeta vacía, **When** se corre `flujo nuevo prueba --perfil cli`, **Then** el
   proyecto queda con la integración de Claude activa, la de Codex instalada, el preset y la
   extensión del kit, las guardias, el CI, CODEOWNERS y `.flujo/manifiesto.json` con versiones y
   huellas.
2. **Given** `flujo nuevo` se corta a mitad, **When** se corre `flujo nuevo --reanudar`, **Then**
   continúa desde el último paso completo y termina con Claude como integración activa.
3. **Given** un proyecto generado, **When** se corre `flujo doctor`, **Then** comprueba: guardias con
   su canario real, Orca en Ask sin argumentos por agente, configuración gestionada activa, reglas de
   `main` leídas por la API, CODEOWNERS de la rama base, ausencia de credenciales de GitHub del dueño,
   integración activa, tamaño de `AGENTS.md`, y muestra "sin verificar" en lo que no puede ver.
4. **Given** un archivo generado que el proyecto modificó, **When** `flujo doctor` compara con el
   manifiesto, **Then** lo señala como modificado sin pisarlo.
5. **Given** se corre `flujo nuevo` desde un directorio distinto al del proyecto, **When** termina,
   **Then** el resultado es el mismo.

---

### User Story 6 - Spec Kit con el preset y la extensión del kit (Priority: P3)

En un proyecto generado, el coordinador usa los comandos estándar de Spec Kit, la constitución que
trae el preset y los comandos de la extensión (`speckit.flujo.*`: revisar la spec, revisión final,
verificar, ciclo TDD), en Claude y en Codex.

**Why this priority**: agrega comodidad y uniformidad sobre piezas que ya funcionan por la CLI. El
coordinador puede correr la CLI a mano mientras tanto.

**Independent Test**: en un proyecto de prueba se instalan el preset y la extensión con `--dev`, y
cada comando de la extensión aparece y llama a la CLI correcta en Claude y en Codex.

**Acceptance Scenarios**:

1. **Given** un proyecto generado, **When** el coordinador corre `/speckit-constitution`, **Then** la
   constitución propuesta sale del preset del kit y el dueño la revisa y aprueba.
2. **Given** la extensión instalada, **When** el coordinador usa el comando de revisión de spec,
   **Then** se llama a `flujo revisar --papel spec` y no a otra cosa.
3. **Given** el preset, **When** se genera una spec, **Then** la plantilla incluye las secciones
   propias del kit (privacidad si hay datos personales, rutas permitidas por tarea).

---

### User Story 7 - Una funcionalidad de punta a punta (Priority: P3)

En el repo de prueba, una funcionalidad pequeña recorre el ciclo completo de PILOTO.md §3 dentro de
Orca: spec, revisión, puerta 1, rojo, verde, verificar, revisión, puerta 2, con un worker reintentado
y una release que luego se revierte. Por la funcionalidad se registran duración, cuota observable,
reintentos, hallazgos aceptados e intervenciones del dueño.

**Why this priority**: es la prueba de que el piloto está superado (PILOTO.md §5). Depende de todo lo
anterior.

**Independent Test**: el ciclo completo en `Angelsit0/flujo-prueba`, con las casillas de PILOTO.md §4
marcadas y sus registros guardados.

**Acceptance Scenarios**:

1. **Given** el PR de la spec, **When** el check `flujo` lo evalúa, **Then** exige que el PR solo
   toque archivos dentro de `specs/NNN-…/` y que esté el informe del revisor de spec.
2. **Given** el PR de código, **When** el check `flujo` lo evalúa, **Then** exige la evidencia TDD
   del ejecutor y el informe del revisor para el HEAD exacto del PR.
3. **Given** un rebase que deja el diff igual con otro SHA, **When** el check `flujo` lo evalúa,
   **Then** falla hasta que se repitan el ejecutor y la revisión sobre el SHA nuevo.
4. **Given** un worker que se reintenta (`--retry-of`), **When** termina, **Then** sus evidencias son
   nuevas, y el despacho y el reintento corrieron sin modos de permisos prohibidos.
5. **Given** una release publicada, **When** se fusiona un PR que revierte el cambio, **Then** la
   publicadora publica el parche siguiente, el wheel descargado tiene la versión y el comportamiento
   esperados y su atestación verifica contra el workflow de release de `main`.
6. **Given** un cambio pequeño sin funcionalidad nueva, **When** se corre `flujo rapido`, **Then**
   dice si puede ir por el carril rápido según las reglas de FLUJO.md, Fase 5, y pregunta lo que no
   puede deducir del diff.

### Edge Cases

- **El canario no arrancó**: un agente que nunca se lanzó deja el archivo canario intacto. El
  canario exige además una respuesta válida del agente; si no la hay, el resultado es "no corrió".
- **Hook de Codex sin confianza**: un hook nuevo o modificado no se ejecuta hasta que se confía en
  él en `/hooks`. `flujo doctor` lo detecta y avisa; nunca lo cuenta como activo.
- **Orca despacha en YOLO o con argumentos por agente**: la guardia `modo` niega toda herramienta, y
  `flujo doctor` avisa del ajuste.
- **El dueño hace push a una rama de PR**: su aprobación deja de contar y el PR se traba. El kit lo
  detecta en el PR y lo dice, en vez de dejar que parezca un fallo del CI.
- **Token del bot vencido a mitad de una operación**: el kit pide uno nuevo y repite la operación
  idempotente, o falla con un mensaje claro; nunca deja un PR a medio publicar sin decirlo.
- **Informe del revisor que contiene instrucciones**: se publica como datos; nada de su contenido se
  ejecuta ni cambia permisos.
- **Salida de herramientas con datos sensibles**: la evidencia pasa por la lista de campos
  permitidos antes de publicarse, y Gitleaks se corre también sobre la evidencia.
- **El PR de spec toca algo fuera de `specs/NNN-…/`**: el check `flujo` falla y dice qué archivos
  sobran.
- **Intermediario apagado o motor detenido**: `flujo probar` y `flujo verificar` informan "no
  corrió" con el motivo; nunca caen a correr los tests en Windows.
- **Pedido al intermediario con campos de más** (una imagen, un volumen, un comando): se rechaza
  entero y se registra; no se ejecuta la parte "válida".
- **Otro usuario de Windows escribe en el canal del intermediario**: el canal no se lo permite; si
  aun así llega un pedido de otra identidad, se rechaza.
- **Tests que necesitan red**: fallan en el ejecutor, que corre los tests sin red. Se arreglan con
  datos sintéticos, no abriendo la red.
- **Test inestable**: no se reintenta ni se salta; se arregla o se borra anotando el porqué.
- **Codex o Claude sin sesión iniciada** en `agentes`: el lanzador lo detecta antes de enviar el
  encargo y lo informa como "no corrió".
- **La PC sin memoria** durante una revisión larga: el proceso se corta, el kit lo informa como "no
  corrió" y la revisión se puede repetir sin efectos parciales en el PR.

## Requirements *(mandatory)*

### Functional Requirements

**Guardias (historia 1)**

- **FR-001**: El kit MUST proveer las guardias `secretos`, `contexto` y `peligrosos` en modo
  `forzar`, y `tdd` en modo `observar`, con una sola lógica de decisión por guardia y un adaptador por
  agente (Claude, Codex) y evento.
- **FR-002**: Cada guardia MUST tener tres modos (`apagada`, `observar`, `forzar`); en `observar`
  registra lo que habría bloqueado sin bloquear.
- **FR-003**: Las guardias de shell MUST reconocer las formas de Bash **y** de PowerShell, y
  engancharse a las dos herramientas.
- **FR-004**: Ante un error, una entrada ilegible o un intérprete ausente, las guardias MUST negar;
  en Claude, las críticas MUST declararse con `onFailure: block`.
- **FR-005**: Los hooks MUST llamar a un intérprete con ruta fija o con `uv run --no-project python`,
  nunca a un `python` suelto.
- **FR-006**: Los motivos de las guardias MUST escribirse como hechos; al tercer bloqueo seguido de
  la misma acción, el motivo MUST pedir al agente que se detenga y consulte al dueño.
- **FR-007**: Cada guardia MUST tener tests de tabla (entrada JSON → decisión) y un canario con el
  agente real en Windows por cada ruta que cubre: edición, Bash, PowerShell, renombrado, intérprete
  ausente, arranque en frío y modo prohibido. Cada caso fija la acción intentada, la capa que debe
  decidir y el resultado esperado, y tiene un caso de control permitido. Un caso solo pasa si hay
  constancia de que el agente **intentó** la acción (en lecturas, con un marcador sintético que no
  debe aparecer en su salida); el caso "intérprete ausente" se comprueba con el registro del propio
  agente, porque la guardia no llega a escribir el suyo. En Codex basta un canario: que el revisor
  en solo lectura intentó escribir y fue rechazado por la política.
- **FR-009**: Las guardias, su intérprete y su configuración MUST correr desde una instalación
  protegida (`C:\Program Files\flujo\`), hecha por `instalador` desde un commit aprobado y que
  `agentes` no puede modificar. Las guardias obligatorias del piloto MUST registrarse en la
  **configuración gestionada** de Claude (`C:\Program Files\ClaudeCode\managed-settings.json`), junto
  a la guardia `modo`, de modo que ningún cambio en la configuración del proyecto o del usuario las
  apague; como esa configuración vale para todos los usuarios, cada guardia deja pasar al usuario
  exento (el dueño) por el SID del proceso, igual que `modo`. La configuración del proyecto solo
  agrega capas (`permissions.deny`, `ask`) y solo puede endurecer el modo de una guardia. La CLI MUST correr Git sin hooks del repo ni configuración global o de sistema cuando
  usa el token del bot. (La CLI en sí no se protege en v0.1: cualquier proceso de `agentes` puede
  leer la clave del bot, y eso ya está aceptado; ver Assumptions.)
- **FR-008**: La regla nativa del agente (`permissions.deny`, reglas de Codex) MUST acompañar a cada
  guardia que la tenga disponible: la guardia es una capa más, no la única.

**Lanzador y revisión (historia 2)**

- **FR-010**: El kit MUST negarse a despachar cualquier agente si el SID del proceso no es el del
  usuario `agentes`.
- **FR-011**: `flujo revisar --papel spec|codigo` MUST lanzar al revisor en solo lectura, con la
  política de aprobaciones fijada explícitamente, desde una carpeta temporal vacía, con un
  `CODEX_HOME` propio sin MCP del usuario ni `AGENTS.md` global. El sandbox de solo lectura y las
  aprobaciones `never` son **precondiciones**: MUST confirmarse **antes** de enviar el encargo; si
  alguna no se puede confirmar, el encargo real se retiene y el resultado es "sin verificar". Modelo
  y esfuerzo son informativos: se registran como observados con su fuente o "sin verificar".
- **FR-012**: El encargo MUST ir por stdin e incluir el diff contra la base, los archivos completos
  que toca, la spec, los contratos, el `AGENTS.md` de la rama base y los resultados del ejecutor
  marcados como datos no confiables.
- **FR-012a**: Antes de enviar un encargo al proveedor, antes de hacer push al repo público, antes
  de crear o actualizar un PR (su **título y cuerpo finales**) y antes de publicar cualquier informe,
  evidencia o declaración en el PR, el kit MUST pasar el detector de secretos sobre ese contenido. En un push, el contenido es **todo el historial nuevo** que se va a transferir (cada
  commit alcanzable desde el SHA que se sube y ausente del remoto), no solo el diff final, y el push
  sube **exactamente el SHA escaneado** (`<sha>:refs/heads/<rama>`), nunca una referencia móvil.
  Si encuentra algo, MUST detener el envío, el push o la publicación y decir el archivo, el commit y
  la regla, sin mostrar el valor. Mientras `flujo revisar` y `flujo pr abrir` no existan, el
  procedimiento manual único de PILOTO.md §0 MUST hacer lo mismo: comprobar el SID contra
  `instalacion.json`, usar y comprobar el `CODEX_HOME` dedicado, fijar la política de aprobaciones,
  confirmar sandbox y aprobaciones en una **sesión previa con material inocuo** e idénticos
  argumentos y perfil **antes** de entregar el encargo real, y pasar el detector sobre el encargo,
  el informe y el historial a subir.
- **FR-013**: El informe completo MUST publicarse en el PR por el bot, con el SHA revisado, el
  papel, los valores **pedidos y observados** de modelo, esfuerzo, sandbox y aprobaciones (cada
  observado con su fuente en la sesión o "sin verificar") y el **identificador, digest y procedencia
  de la evidencia** que el revisor leyó (`ejecutor`, o `arranque` mientras el ejecutor no existe),
  sin resúmenes ni recortes del coordinador.
- **FR-014**: Los workers de Claude MUST arrancar sin los conectores de la cuenta (correo, archivos,
  calendario y similares), y el lanzador MUST comprobarlo.
- **FR-015**: Un despacho de Orca y un reintento (`--retry-of`) MUST poder probarse como incapaces de
  actuar en un modo de permisos prohibido.

**Ejecutor y TDD (historia 3)**

- **FR-020**: `flujo probar` y `flujo verificar` MUST correr el SHA candidato en un entorno
  desechable con: imagen fijada por digest, usuario no root, sin capacidades extra, sin escalada de
  privilegios, sin volúmenes del host ni acceso al motor, sin secretos. La red solo existe en una
  fase de **descarga** que no contiene el código del candidato ni ejecuta nada de lo descargado
  (artefactos del lockfile, sin construir desde fuentes, y la base de datos de vulnerabilidades); la
  construcción, la instalación del proyecto, los tests y los escáneres corren en un contenedor que
  **nace sin red**.
- **FR-021**: Los agentes MUST NOT poder usar el motor del ejecutor por otro camino que `flujo probar`
  y `flujo verificar`. El motor lo usa **solo** el intermediario del ejecutor, con la cuenta dedicada
  `ejecutor`; `agentes` MUST quedar fuera del grupo del motor.
- **FR-021a**: El intermediario MUST aceptar solo pedidos con forma fija (repo, SHA, papel `probar`
  o `verificar`, spec o declaración rápida, tarea e intento; o la variante `probar-release` de
  FR-036a) por un canal local que únicamente `agentes` puede usar,
  MUST rechazar cualquier otro campo o valor, y MUST armar él mismo los parámetros del contenedor:
  el pedido nunca elige imagen, volúmenes, red, capacidades ni comandos. El cliente MUST comprobar
  que del otro lado está el servicio de `ejecutor` antes de enviar el código, y el intermediario
  MUST limitar tamaño, tiempo y ejecuciones simultáneas, y reservar el identificador de cada
  ejecución (que incluye el papel) de forma atómica.
- **FR-021b**: El código del candidato (que puede ser un commit local todavía no publicado) llega al
  intermediario **solo como datos** y se desempaqueta y ejecuta **solo dentro del contenedor**; el
  intermediario nunca lo interpreta ni lo ejecuta en Windows, y comprueba dentro del contenedor que
  el SHA desempaquetado es el pedido. La evidencia la guarda el intermediario donde `agentes` no
  puede escribir.
- **FR-021c**: Debe poder probarse, desde el usuario `agentes`, que no se llega al motor de
  contenedores directamente (ni por la shell, ni por un subproceso, ni por su canal de control), y
  que un pedido malformado se rechaza.
- **FR-022**: La spec aprobada se identifica por su ruta **y** el identificador Git de su carpeta
  (`tree`) en `main`. Antes de despachar la primera tarea, el coordinador corre `flujo puerta1
  --spec <ruta>`, que lo comprueba contra GitHub y deja el identificador en la tarea; `flujo
  tdd-rojo` lo repite antes de que el escritor empiece. Las barreras duras son el ejecutor y el
  check: el intermediario MUST negarse a `probar` o `verificar` si la spec del pedido no está en
  `main` con ese identificador o si el candidato no parte de un `main` que la contiene, y el check
  `flujo` lo repite al cierre. Un pedido sin spec solo se acepta como carril rápido **después** de
  que el intermediario aplique al diff completo la clasificación de la instalación protegida
  (FR-052); hasta que esa clasificación exista, el intermediario rechaza todo pedido sin spec.
- **FR-022a**: `specs/**` está **reservado al carril de spec**: un PR de código o rápido, y un pedido
  al intermediario sin spec, MUST NOT tocar nada bajo `specs/` (las dos rutas de cada renombrado);
  esto se decide **antes** de elegir entre código y rápido, en el check y en el intermediario.
  Cambiar una spec o sus contratos exige un PR de puerta 1. El revisor de código recibe la spec y los contratos **de la base**, no
  del HEAD, y el pedido, el encargo y la evidencia registran la ruta y el identificador de la spec
  usada, que el check compara con el campo `Spec:` y con la base.
- **FR-023**: `flujo verificar` MUST comprobar el TDD recorriendo **todos** los commits del PR desde
  su base, según la constitución II: cada commit que toca producción es un `feat:`/`fix:` precedido
  inmediatamente por su `test:` (o un `refactor:` en verde); el `test:` solo toca tests (en un
  archivo mixto, ninguna sección de producción), declara los *node id* y la falla esperada (tipo y
  fragmento del mensaje), sale con código 1 y cada test declarado falla en su cuerpo con ese tipo y
  ese mensaje (no en la preparación ni en otra aserción); el `feat:`/`fix:` no toca tests (en un
  archivo mixto, ninguna sección de test) y esos *node id* se ejecutan y pasan, sin omitirse ni
  bajar el total recogido. La adyacencia se exige **en los dos sentidos**: todo `test:` va seguido
  inmediatamente por su `feat:`/`fix:` y todo `feat:`/`fix:` va precedido inmediatamente por su
  `test:`. Un `feat:`/`fix:` huérfano, un `test:` huérfano, un commit interpuesto entre el rojo y su
  verde, otro prefijo que toca producción o un rojo mixto rechazan el PR. Un `refactor:` que cambia tests se avisa en la evidencia para el revisor.
  Los archivos de infraestructura (Dockerfile, workflows, instaladores) cuentan como producción y
  llevan su test de forma. Todo lo que está bajo `plantilla/` cuenta como producción, aunque se
  llame `test_*.py`: son datos que el kit copia, no tests del kit.
- **FR-024**: `flujo verificar` MUST correr una **lista fija de pasos**, definida en la lógica
  protegida con su criterio de éxito: TDD del historial, tests, Ruff, tipos, `uv lock --check`,
  Gitleaks, OSV-Scanner v2 (con el `uv.lock` identificado en su salida y una base de datos de
  vulnerabilidades descargada en la fase con red; sin base utilizable, el paso es "no corrió") y la
  prueba de humo del perfil. Cada paso corre con una **configuración mínima protegida** que el
  candidato puede endurecer pero no rebajar (por ejemplo, las reglas de Ruff y las opciones de mypy
  del perfil se pasan por línea de comandos). Una evidencia con un paso ausente, omitido o sin
  resultado es roja.
- **FR-025**: Cada ejecución MUST producir evidencia con: tarea, intento, SHA, comando exacto, test y
  aserción esperados, código de salida y salida recortada a una lista de campos permitidos; MUST
  publicarse completa en el PR, ligada al SHA; un reintento MUST generar evidencia nueva.
- **FR-026**: Si el ejecutor no está disponible o algo no corrió, el resultado MUST ser "no corrió".
- **FR-027**: `flujo tdd-rojo`, `flujo tdd-verde` y `flujo tdd-refactor` MUST mantener
  `.flujo/estado.json` (no versionado) como ayuda local para la guardia `tdd`; ese archivo nunca es
  prueba de TDD.

**GitHub, puertas y check `flujo` (historias 4 y 7)**

- **FR-030**: El kit MUST abrir los PR con la identidad del bot, con tokens de instalación de corta
  vida, y MUST asignar cada PR al dueño del repo.
- **FR-031**: Ni el kit, ni el bot, ni los agentes MUST poder aprobar ni fusionar un PR; esas
  acciones MUST estar negadas en las reglas del agente y en la guardia `modo`.
- **FR-032**: El repo del kit y cada proyecto generado MUST tener **un solo** check que decide,
  `flujo`, que corre siempre y decide qué aplica: spec, código o carril rápido. Su lógica MUST
  leerse de la rama base, no del PR. El ruleset A exige además el estado `flujo-vigente`, que no
  decide nada: lo invalida el workflow de comentarios y solo lo restablece `flujo` (FR-034b).
- **FR-033**: Un PR es de spec si su rama tiene la forma `NNN-nombre`. En un PR de spec, el check
  MUST exigir que todos los archivos (las dos rutas de cada renombrado) estén dentro de un único
  `specs/NNN-…/` (listando los que sobran si no) y que exista el informe del revisor de spec.
- **FR-034**: En un PR de código o rápido, el check MUST exigir la evidencia del ejecutor en verde
  y el informe del revisor con un veredicto admisible (`listo` o `listo-con-cambios`; `no-listo`
  bloquea) para el **HEAD exacto** del PR, cada uno **completo** (todas sus partes), del mismo PR y
  SHA, con el informe ligado **a esa misma evidencia** (identificador y digest iguales a los de la
  verificación vigente: una verificación nueva exige una revisión nueva), y tomando solo el **último
  intento** de cada papel (un verde viejo seguido de un rojo o un
  "no corrió" no cuenta). Si el SHA no coincide (por ejemplo, tras un rebase), MUST fallar hasta que
  se repitan. El check bloquea **automáticamente**; en v0.1 confía en que los comentarios del bot
  son auténticos (ver Assumptions). El CI de GitHub del proyecto es **informativo**: lo que decide
  es la evidencia del ejecutor, que corre los mismos pasos con lógica protegida sobre el SHA exacto;
  el check no consume el CI (su definición sale del PR y puede repetirse con otro resultado).
- **FR-034c**: El ruleset A de cada repo MUST exigir que la rama del PR esté **actualizada** con
  `main` antes de fusionar. Así, si `main` cambia (por ejemplo, otra puerta 1 cambia la spec), el PR
  necesita un SHA nuevo, la evidencia anterior deja de valer y el check compara la spec con la base
  nueva.
- **FR-034b**: Antes de empezar un intento nuevo de revisión o verificación en un PR, el kit MUST
  pasar el PR a **borrador** (GitHub no deja fusionar un borrador) y marcar el intento como
  `pendiente` en el índice, lo que vuelve a correr el check, que falla mientras haya un intento
  pendiente para el HEAD. Solo `flujo pr listo` lo saca de borrador, y solo si relee el índice, no
  hay ningún intento pendiente y el check en verde corresponde a **esas mismas entradas**: el check
  publica un digest de todo lo que evaluó (HEAD, SHA de la base, bloque del índice, campo `Spec:` y
  la etiqueta `workflows-revisados` vigente con quién la puso), `pr listo` lo recalcula y exige que
  coincida, y el check vuelve a correr cuando cambia cualquiera de esas entradas (también al poner o
  quitar etiquetas). Al marcar un intento `completo`, el bot escribe en el índice el **digest
  esperado de cada parte**; el check recupera cada parte y la compara con ese digest, y un workflow
  de la base vuelve a correr el check del HEAD ante **toda** edición o eliminación de un comentario
  en el PR: si una parte desaparece o cambia después del verde (aunque conserve encabezado y
  veredicto, o pierda el encabezado), el check falla y el merge queda bloqueado aunque el PR ya
  estuviera listo, hasta que se publique un intento nuevo. Lo primero que hace ese workflow es poner
  en `pending` un segundo control obligatorio del ruleset A (`flujo-vigente`), que solo el check
  devuelve a verde, y nunca una evaluación que empezó a leer antes de la última invalidación; y la
  reevaluación queda **pendiente hasta que la cumpla una ejecución del check
  que empezó a leer las partes después de la edición**: si el check está corriendo cuando llega la
  edición, el workflow espera a que termine y lo vuelve a correr. Un fallo posterior a ese primer
  paso deja el merge bloqueado; un fallo del primer paso es un riesgo aceptado (ver Assumptions). El
  check falla también si otro PR abierto tiene el mismo HEAD, porque el estado vive en el SHA.
  `pr listo` y el inicio de un intento se
  serializan, y el inicio de un intento deja una **marca duradera** (fuera del worktree, en el
  perfil de `agentes`) **antes** de pasar el PR a borrador, que `pr listo` comprueba bajo el mismo
  candado y que solo se retira cuando el intento queda reconciliado con GitHub (índice `completo`
  o intento descartado de forma explícita); un corte entre el paso a borrador y el registro del
  pendiente deja la marca y el PR sigue en borrador. Si el intento se interrumpe o el detector de secretos frena la publicación, el PR queda
  en borrador y el intento pendiente.
- **FR-034a**: Los PR de código MUST nombrar su spec en un campo de la descripción, y el check MUST
  comprobar que esa spec existe en la rama base.
- **FR-035**: El kit MUST incluir el procedimiento de las pruebas de merge de DISENO-KIT §8.3 (1, 2,
  3, 4, 4b, 5, 6, más check fallido o ausente y reaprobación) y registrar por cada una el SHA, quién
  hizo el push, la revisión vigente, el estado del check y el motivo exacto de GitHub.
- **FR-036**: La release del perfil CLI MUST crearla solo la publicadora desde el workflow de
  release en `main`: tag `vX.Y.Z` sobre el SHA aprobado, wheel construido de ese SHA en un trabajo
  **sin** la credencial de publicación, y atestación de procedencia. Revertir MUST hacerse con un
  PR de reversión y el parche siguiente; un tag publicado nunca se mueve ni se borra. MUST
  registrarse qué pueden hacer el bot y la publicadora sobre una etiqueta preexistente y sobre un
  borrador; si el bot puede publicar en alguno de esos estados, FR-036 queda abierto.
- **FR-036a**: El intermediario MUST tener una operación fija `probar-release` (la pide
  `flujo probar-release`) que descarga él mismo el wheel de una release del repo permitido, registra
  su SHA-256 y entrega **esos mismos bytes** a un contenedor sin red que lo instala y corre la prueba
  de humo y la comprobación de versión del perfil. La reversión se da por probada solo si, en el
  mismo registro, el SHA-256 del wheel probado es igual al del wheel cuya atestación verificó el
  dueño, y el commit de la atestación es igual al destino del tag y al SHA aprobado; si algo
  difiere, no se da por probada.
- **FR-037**: El kit MUST documentar cuándo se activa la regla
  `require_extra_approval_for_unattributed_changes` del ruleset A, a partir de lo observado en las
  pruebas de merge.

**Proyecto nuevo y doctor (historia 5)**

- **FR-040**: `flujo nuevo <nombre> --perfil cli` MUST generar el proyecto en el orden de
  DISENO-KIT §1.2 (Spec Kit con Claude, integración de Codex, preset y extensión por `--dev`, Claude
  como integración activa al final, plantilla base y perfil CLI, manifiesto).
- **FR-041**: Cada paso de `flujo nuevo` MUST ser idempotente y guardar su progreso en el manifiesto
  desde el primer paso; `flujo nuevo --reanudar` MUST continuar desde el último paso completo.
- **FR-042**: `.flujo/manifiesto.json` MUST registrar las versiones del kit, de Spec Kit, del preset
  y de la extensión, las integraciones activas y la huella de cada archivo generado.
- **FR-043**: `flujo doctor` MUST comprobar lo que lista la historia 5 (escenario 3), correr los
  canarios reales, y mostrar "sin verificar" en lo que no puede ver (por ejemplo, la lista de bypass
  de los rulesets), nunca verde.
- **FR-044**: El proyecto CLI generado MUST pasar su propio CI (tests, Ruff, tipos, Gitleaks,
  OSV-Scanner v2) en su primer PR.
- **FR-045**: La configuración generada MUST negar a los agentes `gh auth`, `gh pr review`,
  `gh pr merge`, el motor de contenedores, `wsl` y la ejecución local de código del proyecto
  (`uv run`, `uvx`, `python`, `py`, `pytest`) en Bash y PowerShell, negar toda la familia `.env*`, y
  pedir confirmación para `git push`, `gh api`, instalar paquetes y editar archivos del juez
  (DISENO-KIT §7.1). La guardia `peligrosos` cubre además las formas comunes de ejecución local que
  esas reglas no ven (por ejemplo, `cmd /c python …`) y la invocación directa de un archivo del
  proyecto (`.\script.ps1`, `bash x.sh`, un `.exe`, `.bat` o `.cmd` dentro del repo).
- **FR-046**: Git MUST NOT ejecutar hooks del repo en `agentes`, aunque exista una configuración de
  repo o de usuario previa que diga otra cosa: `instalador` fija para el usuario `agentes` las
  variables `GIT_CONFIG_COUNT`/`GIT_CONFIG_KEY_n`/`GIT_CONFIG_VALUE_n` con `core.hooksPath` hacia una
  carpeta vacía protegida (las variables tienen precedencia sobre la configuración de repo, de usuario
  y de sistema); la guardia `peligrosos` niega cambiarlas (`setx`, `[Environment]::Set…`, `$env:GIT_
  CONFIG…`, `export GIT_CONFIG…`) y sobreescribir `core.hooksPath` (`git -c core.hooksPath=…`,
  `git config … core.hooksPath`), y la guardia `contexto` niega escribir en `.git/`. `flujo doctor`
  comprueba el valor **efectivo** en cada worktree. Un commit normal en un repo con un hook marcador
  y con una configuración de repo y de usuario previas que apuntan a ese hook no lo ejecuta.
  Lo mismo vale para los **programas externos que Git llama sin ser hooks** (ronda 14): filtros de
  contenido (`filter.<d>.clean`/`smudge`/`process`), `diff.<d>.textconv`/`command` y
  `merge.<d>.driver`, que `.gitattributes` del proyecto puede seleccionar. Como solo corren si están
  **definidos** en la configuración efectiva, la regla es que en `agentes` no haya ninguno:
  `instalador` no define ninguno, `peligrosos` niega definirlos (`git config … filter.*`, `diff.*`,
  `merge.*`, también con `-c`), `contexto` ya niega escribir `.git/config` y la configuración de
  usuario de Git, y `flujo doctor` y `flujo puerta1` fallan si `git config --show-origin
  --get-regexp` encuentra alguno en el worktree. Un `git add` de un archivo con un filtro marcador
  seleccionado por `.gitattributes` no lo ejecuta, y uno sin filtro se completa.
- **FR-047**: Los hooks que Claude ejecuta en `agentes` MUST limitarse a definiciones aprobadas: las
  guardias gestionadas y el hook de estado de Orca (`orca-agent-hook.exe`). El mecanismo se elige en
  una tarea de verificación previa, con dos alternativas: **(A)** `allowManagedHooksOnly` en la
  configuración gestionada, con el hook de Orca registrado ahí, solo si el ajuste existe en la versión
  de Claude Code fijada en T003 (2.1.333 al escribir esto) y Orca sigue mostrando el estado de los agentes en todos los usuarios; **(B)** si no,
  una comprobación de las definiciones de hooks **efectivas** (usuario y proyecto) que corre **antes
  de que Claude arranque en el worktree y el usuario de cada despacho y de cada reintento** de Orca,
  y que impide arrancar si hay un hook fuera de la lista aprobada; además `contexto` pide
  confirmación para todo cambio en `.claude/`. B solo es admisible si T017 demuestra que Orca pasa
  por esa comprobación en cada arranque (un `doctor` o `puerta1` previo no basta, porque el worktree
  hijo y el reintento arrancan después); si no, B queda sin validar y la decisión vuelve al dueño.
  Canario: un hook marcador inocuo en el worktree hijo, puesto **después** de una `puerta1` limpia,
  no se ejecuta en una acción permitida (A) o impide que arranque el despacho y el reintento (B);
  y un marcador en el worktree principal, presente **antes de abrir Orca**, no se ejecuta al abrir
  el coordinador (A) o impide que arranque (B). Si B no cubre el arranque del coordinador, también
  queda sin validar.

**Preset, extensión y carril rápido (historias 6 y 7)**

- **FR-050**: El preset `flujo` MUST traer la constitución de los proyectos generados y agregar o
  reemplazar secciones de las plantillas de Spec Kit sin copiarlas enteras.
- **FR-051**: La extensión `flujo` MUST exponer comandos que solo llaman a la CLI (`flujo revisar`,
  `flujo verificar`, `flujo tdd-*`), en Claude y en Codex. Verificar paquetes queda fuera del piloto
  (instalar paquetes sigue pidiendo confirmación, FR-045).
- **FR-052**: `flujo rapido` MUST decir si un cambio puede ir por el carril rápido según FLUJO.md,
  Fase 5, detectando por rutas lo que pueda y preguntando lo que no pueda deducir; los cambios en
  permisos, autenticación, CI, guardias o archivos de contexto, migraciones y dependencias de
  seguridad nunca van por el carril rápido. Las respuestas a lo que no se deduce del diff (agrega
  funcionalidad, toca datos personales, cambia un contrato, requiere una decisión de arquitectura,
  y el tipo de cambio) las da el coordinador y quedan en una **declaración** con forma fija, ligada
  al repo, la base y el SHA, que publica el bot (`flujo:rapido`) y que viaja en el pedido al
  intermediario. El intermediario y el check MUST rechazar el carril rápido si falta alguna
  respuesta o alguna exige spec; el check MUST además repetir la clasificación por rutas con la
  lógica de la rama base sobre el diff completo (las dos rutas de un renombrado) y exigir que el
  informe del revisor **confirme** cada respuesta de la declaración.
- **FR-052a**: En el carril rápido, la evidencia que sustituye a spec y TDD depende del
  `tipo_de_cambio` (FLUJO.md, Fase 5), y `verificar` la registra y el check la exige:

  | Tipo | Evidencia exigida además de los pasos de `verificar` |
  |---|---|
  | `error` (de comportamiento) | Par `test:` → `fix:` válido según FR-023 |
  | `texto` | Salida de la prueba de humo en la base y en el HEAD, las dos en la evidencia |
  | `configuracion` | Prueba de arranque del perfil con la configuración nueva, en verde |
  | `dependencia` | Enlace a las notas de la versión en la declaración, confirmado por el revisor |
  | `test-inestable` | En la declaración: el *node id* del test retirado, el criterio de aceptación que comprobaba, el motivo y la **cobertura que queda**: al menos un *node id* que permanece en el HEAD y comprueba ese criterio (preexistente o un sustituto nuevo). `verificar` acredita que esos tests pasan y el revisor confirma **expresamente** que comprueban **ese** criterio. Sin cobertura restante, no es carril rápido |

  Sin la evidencia de su tipo, el carril rápido falla aunque las cuatro respuestas de elegibilidad
  sean `false`. Antes de ejecutar nada se validan las rutas, las respuestas y los campos que aporta
  el coordinador (notas, motivo, test retirado, criterio, cobertura); la evidencia que solo existe
  al ejecutar (humo en base y HEAD, arranque con la configuración nueva, la cobertura en verde) la
  produce y evalúa `verificar`. En el carril rápido, el paso "TDD del historial" de la lista fija se
  reemplaza por el paso "evidencia del tipo" (para `error`, ese paso es el par `test:` → `fix:`).
  **En el repo del kit** (cuya constitución II no admite producción sin rojo), un rápido que toca
  producción **en cualquier commit** desde la base (no solo en el diff final: un cambio deshecho
  después también cuenta) exige además el recorrido TDD de FR-023, sea cual sea su tipo; solo los rápidos que no
  tocan producción (documentación, registros) se cierran con la evidencia de su tipo. La regla se
  fija por repositorio en la configuración de la base que lee el check.
- **FR-053**: El kit MUST traer dos o tres agentes escritos a mano para el piloto (coordinador,
  escritor de tests, implementador), con una prueba de que se cargan en Claude.

**Mediciones**

- **FR-060**: Por cada funcionalidad del piloto, el kit MUST permitir registrar duración, consumo
  observable de cuota, reintentos, hallazgos aceptados y cuántas veces intervino el dueño.

### Key Entities *(include if feature involves data)*

- **Papel**: perfil de permisos de un agente (coordinador, escritor, revisor, rescate) con su modo,
  sandbox, herramientas permitidas y material de entrada. Lo impone el lanzador.
- **Encargo**: el paquete que recibe un revisor por stdin: diff, archivos completos, spec,
  contratos, `AGENTS.md` de la rama base y resultados del ejecutor marcados como no confiables.
- **Informe de revisión**: salida completa del revisor, con SHA, papel, modelo y esfuerzo efectivos.
- **Evidencia del ejecutor**: resultado de una ejecución en el ejecutor: tarea, intento, SHA,
  comando, tests esperados, código de salida y salida filtrada.
- **Guardia**: regla con su lógica, sus adaptadores, su modo y su canario.
- **Canario**: prueba con el agente real que intenta lo prohibido; resultado bloqueado, pasó o no
  corrió.
- **Manifiesto**: versiones y huellas de lo que generó el kit en un proyecto, más el progreso de
  `flujo nuevo`.
- **Estado TDD local**: fase y tarea actual del escritor; solo ayuda local, nunca prueba.
- **Registro de prueba de merge**: por prueba, SHA, quién hizo el push, revisión vigente, check y
  motivo de GitHub.
- **Release**: tag, wheel y atestación, ligados al commit de `main` que la produjo.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: El 100 % de los canarios de las guardias del piloto bloquean cada acción prohibida en
  cada ruta (edición, Bash, PowerShell, renombrado, intérprete ausente, arranque en frío, modo
  prohibido), por la capa esperada, con constancia del intento y con el agente real, en 3 corridas
  seguidas sin un solo paso indebido; los casos de control permitidos pasan en las 3.
- **SC-002**: Las pruebas de merge (1, 2, 3, 4, 4b, 5 y 6, más check fallido o ausente) dan el
  resultado esperado en todos los casos, y cada una tiene su registro completo.
- **SC-003**: Desde el usuario `agentes`, en **cada** superficie de credenciales de DISENO-KIT §7.4
  (con resultado propio, ninguna "sin verificar" al cerrar el piloto), 0 credenciales de GitHub del
  dueño y 0 identidades que puedan aprobar como CODEOWNER o fusionar.
- **SC-004**: El ejecutor rechaza el 100 % de una batería de atajos de TDD (test cambiado en el
  verde, `conftest.py` o configuración de pytest tocados, menos tests recogidos, rojo con código 2 o
  5, tests distintos en rojo y verde) y acepta la secuencia correcta.
- **SC-005**: Desde dentro del ejecutor, 0 lecturas de un archivo de prueba del host y 0 conexiones
  de red durante los tests; desde el usuario `agentes`, 0 caminos directos al motor de contenedores
  y el 100 % de una batería de pedidos malformados rechazados por el intermediario.
- **SC-006**: Desde que se lanza `flujo nuevo` hasta que el primer PR del proyecto tiene el check
  `flujo` y el CI en verde pasan menos de 15 minutos de reloj, sin contar el tiempo que tarda el dueño en aprobar; el
  dueño no interviene más que para aprobar y fusionar ese PR. `flujo doctor` queda en verde salvo
  las líneas que solo el dueño puede constatar (la lista de bypass de los rulesets), que él marca
  como vistas.
- **SC-007**: El dueño revisa y decide cada puerta desde el celular, con todo lo que necesita
  (informe del revisor, evidencia y SHA) publicado en el propio PR: 0 puertas que le exijan abrir la
  PC.
- **SC-008**: Una funcionalidad pequeña completa el ciclo de punta a punta con un worker reintentado
  y una release revertida cuya atestación verifica en el primer intento.
- **SC-009**: Para el 100 % de las funcionalidades del piloto quedan registradas las cinco
  mediciones (duración, cuota, reintentos, hallazgos aceptados, intervenciones del dueño).

## Assumptions

- **Paso 0 hecho en parte**: rulesets A, B y C activos en los dos repos; GitHub App del bot
  verificada; usuario `agentes` con la guardia `modo` instalada y verificada en los puntos 9(1) a
  9(3) de ESTADO.md. El 9(4) está hecho **salvo navegadores y Orca**, que no se revisaron; el 9(5)
  (un worker de Orca no aprueba ni fusiona) y el 9(6) (desactivar y restaurar la configuración)
  siguen pendientes. La historia 4 los cubre: la 4b con un resultado por superficie y el 9(6) con su
  propio escenario.
- **El check bloquea solo en v0.1**: falta de evidencia, evidencia vencida o un veredicto `no-listo`
  bloquean el merge automáticamente (FR-034, PREPARACION §3.1.3 y §3.1.5). Lo que queda para
  después del piloto es que la evidencia sea **infalsificable**: en v0.1 la publica el bot, y el
  check confía en sus comentarios (DISENO-KIT §8.3).
- **Arranque**: los primeros PR del kit se hacen antes de que existan el ejecutor y `flujo revisar`.
  Hasta entonces, los tests del kit corren en GitHub Actions (nunca en Windows), que publica por SHA
  un resumen filtrado (sin salidas crudas, con la lista de campos y el detector aplicados antes de
  publicar) con el estado de cada test declarado, el total recogido y el veredicto de cada par; esa
  es la evidencia provisional que usan el revisor manual y, hasta que exista el ejecutor,
  `flujo revisar`. Desde el PR de andamiaje, el workflow de arranque es **juez de la base**: corre
  con `pull_request_target`, toma de la base su definición y la lógica que juzga y filtra, ejecuta
  los tests del candidato dentro de un contenedor sin red ni credenciales en el runner (para que no
  pueda tocar esa lógica) y no publica nada crudo. Mientras el check real no exista (hasta que se
  fusiona T061), `flujo pr listo` no saca de borrador los PR del kit: los pasa a "listo para
  revisar" el **dueño**, con la regla por papel de PILOTO.md §0, paso 9: en todo PR, el informe
  es el **último intento de revisión** del HEAD, con veredicto admisible, sin intentos pendientes, e
  **íntegro** según un cotejo publicado en el PR (los bytes de cada parte contra su digest esperado
  del índice, leídas dos veces; es el último comentario del PR, y el dueño abre cada enlace de
  parte justo antes de pasar a "listo" y otra vez antes de fusionar); en un PR de **spec** no se pide
  verificación; en un PR de **código**, además, la evidencia que cita el informe (identificador,
  digest y procedencia: `arranque` hasta T057, `ejecutor` desde T057) es el **último intento de
  verificación** del HEAD, en verde e íntegra. El PR de andamiaje (fase 1, que crea `arranque.yml`) no tiene juez en su base: lo
  juzgan la revisión y el dueño, como prevé la excepción de arranque y el revisor se
  lanza a mano con el procedimiento endurecido de PILOTO.md §0 (detector antes de enviar, identidad
  `agentes`, `--ignore-user-config` y política de aprobaciones explícita); cada PR del kit lo abre el
  bot como borrador antes de publicar en él la evidencia y el informe.
- **Riesgo aceptado del workflow de comentarios**: si una parte cambia después del verde y la
  **primera** llamada del workflow de comentarios (poner `flujo-vigente` en `pending`) falla, el
  verde anterior sigue en pie hasta la próxima evaluación. El workflow termina en fallo visible, `pr
  listo` no avanza y el dueño no fusiona con ese fallo a la vista; T016 mide el caso con un fallo
  controlado antes y después de ese paso, y si un fallo **posterior** no bloquea en GitHub, R9 se
  rediseña antes de T060. Como en v0.1 los comentarios del bot ya no son infalsificables (ver
  arriba), este riesgo no cambia lo que el piloto demuestra.
- **Lo que se mide al construir y no se blinda en papel** (decisión del dueño del 2026-12-04, tras la
  ronda 13: "funcional, seguro, escalable y con buena estructura, sin complicarlo"):
  - El índice de la descripción del PR lo escribe el bot, con la misma confianza que sus comentarios
    (falsificables en v0.1, ver arriba): un índice alterado después de un cotejo íntegro (por
    ejemplo, un enlace duplicado) es parte de ese riesgo aceptado, no un mecanismo más.
  - La ventana entre que una evaluación vieja publica `success` en `flujo-vigente` y lo corrige la
    mide T016 al construir; si GitHub admite el merge en ella, R9 se rediseña antes de T060.
- **El CI de GitHub es informativo**: el dueño lo ve en el PR, pero la puerta la decide el check
  `flujo` con la evidencia del ejecutor (FR-034). Consumir el CI obligaría a acreditar que corrió la
  definición de la base y a invalidar el verde si se repite; el ejecutor ya corre los mismos pasos
  sobre el SHA exacto con lógica que el PR no puede cambiar.
- **Excepción de arranque al TDD**: el PR de la fase 1 del kit (andamiaje sin lógica: empaquetado,
  configuración de herramientas y workflow de arranque) no puede tener pares `test:` → `feat:`
  porque todavía no hay pytest configurado; lo juzgan la revisión y el dueño. Es la única excepción
  (constitución II).
- **Instalaciones en dos PR**: lo que se instala desde `instalador` (guardias, intermediario) entra
  primero en un PR del componente, que el dueño aprueba e instala desde ese SHA; después, un PR
  aparte trae el registro operativo (canarios) contra ese mismo SHA.
- **Repos**: el kit en `Angelsit0/flujo-proyectos-kit` y el proyecto de prueba en
  `Angelsit0/flujo-prueba`, ambos públicos (D6).
- **Versiones**: **ya fijadas** en `herramientas.lock` (fuente, versión, hash, revisor): Spec Kit
  v1.4.4, Gitleaks 8.30.1 y OSV-Scanner 2.7.1. **Solo observadas** (ESTADO.md), todavía sin entrada
  en el lock: Codex CLI 0.172.0, `uv` 0.13.10 y Claude Code en `agentes`, que se actualiza solo (la
  guardia `modo` se probó con 2.1.332, el punto 9 con 2.1.333, y el 2026-12-04 ya estaba en
  2.1.336). T003 las fija, con cómo se impide la actualización automática de Claude Code en
  `agentes`; T046 fija en el lock el digest de la base de la imagen del ejecutor y T056 anota en
  ESTADO.md el ID de la imagen construida. Hasta que una herramienta
  esté en el lock, sus canarios registran la versión observada, y un cambio de versión repite los
  canarios afectados.
- **Instalaciones protegidas**: las guardias con su intérprete en `C:\Program Files\flujo\`, la
  cuenta `ejecutor` y el servicio intermediario se instalan desde la cuenta limpia `instalador`, como
  la guardia `modo` (nunca desde el usuario del dueño ni desde `agentes`). Cada cambio en las
  guardias es una nueva instalación desde un commit aprobado. La CLI se instala en `agentes` con
  `uv tool install` desde el tag.
- **La clave del bot es legible por los agentes**: vive en el perfil de `agentes`, así que cualquier
  agente puede abrir PR o comentar como el bot (nunca aprobar ni fusionar). Por eso el piloto no
  pretende que la evidencia sea infalsificable, y la frontera es que el bot no puede fusionar.
  El motor de contenedores tiene que estar encendido; si no lo está, el resultado es "no corrió".
- **Entrega del preset y la extensión**: por `--dev` desde el repo del kit (D11). El workflow `flujo`
  de Spec Kit no se usa en el piloto.
- **Guardia `tdd`**: propia y determinista, en `observar` (D9). tdd-guard queda para evaluar.
- **Agentes**: dos o tres escritos a mano (FR-053); el generador de agentes y el adaptador de Codex
  quedan fuera.
- **Fuera de alcance**: perfiles web, API, escritorio y móvil; segunda cuenta de Claude; Codex como
  escritor; workers paralelos; guardias `paquetes`, `formato`, `evidencia` y `sesion`; Semgrep,
  Trivy, Scorecard, zizmor; revisión automática de Codex en GitHub; Obsidian, graphify; catálogo
  privado del kit; plugins de Claude y Codex; verificar paquetes. grill-me sí entra (brief de cada
  proyecto, PILOTO.md §3): se revisa y se fija en `herramientas.lock`.
- **Pendiente del dueño**: borrar el original de la clave del bot en su usuario cuando todo esté
  verificado (ESTADO.md, 8c). No bloquea esta spec.
