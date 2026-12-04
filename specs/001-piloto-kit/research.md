# Research: Piloto del kit flujo (v0.1)

Fase 0 del plan. Cada decisión dice qué se eligió, por qué y qué se descartó. Las marcadas
**"verificar en T…"** se apoyan en un dato que todavía no se comprobó en esta PC: la tarea indicada
lo comprueba con un canario **antes** de construir encima y deja lo observado en `docs/piloto/`
(no aquí: esta carpeta queda congelada por la puerta 1). Si lo observado cambia una decisión, el
cambio vuelve a este archivo por un PR de puerta 1, y las tareas que dependen de la spec actualizan
su identificador (`tree`).

Datos comprobados el 2026-12-01 en el usuario `agentes`: Spec Kit 1.4.4 (`specify init --here
--integration claude --script ps` crea solo `.specify/` y `.claude/skills/speckit-*`); `codex exec`
0.172.0 ofrece `--json` (eventos JSONL), `--ignore-user-config` (no lee `config.toml`; la sesión
sigue usando `CODEX_HOME`), `--output-schema`, `-o`, `-c clave=valor` y `--skip-git-repo-check`;
Claude Code 2.1.333 ofrece `--strict-mcp-config`, `--bare`, `--setting-sources` y
`--permission-mode`; la guardia `modo` niega a `agentes` cualquier comando de shell que nombre el
motor de contenedores. En la ronda 3 de revisión, `codex exec ... --ignore-user-config -s read-only
-c approval_policy="never"` arrancó y su encabezado de texto informó `approval: never`, `sandbox:
read-only`, el modelo y el esfuerzo efectivos; falta saber (T035) si esa información sale **antes**
de leer stdin y si está también en los eventos `--json`.

Historia: la ronda 1 de Codex (2026-12-01, `NO LISTO`, 8 bloqueantes) cambió R2, R3, R4, R6, R7,
R8, R9 y R10 y agregó R13 y R14. La ronda 2 (`NO LISTO`, 7 bloqueantes) cambió R2 (registro en la
configuración gestionada), R3, R4, R6 (carril rápido y release en el intermediario), R7 (rojo mixto
y mensaje de la aserción), R8 (detector antes del push, ciclo de intentos), R9 (CI, intento
pendiente, spec atada a la base) y R13 (procedimiento manual endurecido). La ronda 3 (`NO LISTO`,
7 bloqueantes) llevó al CI informativo, la rama actualizada, `specs/**` reservado, la adyacencia en
los dos sentidos y Git sin hooks. La ronda 9 (`NO LISTO`, 3 bloqueantes, sobre el HEAD del PR #8)
agregó el digest esperado de cada parte en el índice, la reevaluación ante toda edición o
eliminación de comentarios y el último intento de revisión en el cotejo del dueño. La ronda 10
(`NO LISTO`, 3 bloqueantes, sobre `acf31ef`) agregó la reevaluación que no se pierde durante un
recálculo, el cotejo de integridad publicado (`flujo:cotejo`) y la regla por papel del paso 9, la
condición del nombre nuevo en R7 y la distinción entre versiones fijadas y observadas. La ronda 11
(`NO LISTO`, 4 bloqueantes, sobre `ac3b2d3`) agregó el control `flujo-vigente` que el workflow de
comentarios invalida primero, un HEAD por PR, `inicio_lectura`, el cotejo leído dos veces con la
comprobación de enlaces del dueño y la identificación del módulo en el rojo por nombre nuevo. La ronda 12 (`NO LISTO`, 4 bloqueantes, sobre `4eda572`) agregó el inicio del intento manual antes del encargo, la marca "edited" en la comprobación del dueño, `invalidado=` contra `inicio_lectura` para que una evaluación vieja no restablezca `flujo-vigente`, y el archivo y la línea de la aserción en `Flujo-Falla:`. La ronda 8
(`NO LISTO`, 5 bloqueantes) llevó el detector de
título y cuerpo al procedimiento manual, metió el contenido de las partes en `entradas` con un
workflow para comentarios editados o borrados, fijó el último intento en la revisión del dueño,
decidió el TDD de los rápidos del kit por commit y ordenó el cierre de la puerta (commit, borrador
y recién entonces la revisión del HEAD). La ronda 7 (`NO LISTO`, 4 bloqueantes) ató el verde a todas las
entradas del check, exigió cobertura restante al retirar un test, fijó el TDD para los rápidos de
producción del kit y llevó el detector al título y cuerpo del PR. La ronda 6 (`NO LISTO`, 5
bloqueantes) hizo de `arranque.yml` un
juez de la base, agregó la marca duradera de intento, el coordinador en T017, el criterio del
sustituto y la evidencia del tipo en `verificar`. La ronda 5 (`NO LISTO`, 5 bloqueantes) agregó el resumen filtrado
y completo de `arranque.yml`, la condición de la alternativa B de hooks, la evidencia por tipo del
carril rápido, `pr listo` sin carreras y el digest fuera de la evidencia. La ronda 4 (`NO LISTO`, 6
bloqueantes) cambió R4 (sesión previa
también en el procedimiento manual), R6 (lista fija de pasos con configuración mínima protegida),
R7 (`plantilla/` es producción), R8 (push del SHA escaneado), R9 (revisión ligada a la evidencia,
declaración del carril rápido) y R13 (variables de Git, hooks de Claude con dos alternativas,
evidencia del arranque).

## R1. Lenguaje, empaquetado y herramientas del repo del kit

- **Decisión**: Python ≥ 3.12, gestionado con `uv`. Un solo paquete `flujo` en `cli/flujo/`
  (backend `uv_build` con `module-root = "cli"`), con el comando `flujo`. Tests con pytest; Ruff
  para lint y formato; mypy estricto para tipos. `uv.lock` versionado. La CLI se instala en
  `agentes` con `uv tool install` desde el tag.
- **Por qué**: DISENO-KIT §1.1; el kit "come su propia comida" en el ejecutor.
- **Descartado**: pyright o ty (agregan Node o una herramienta joven sin necesidad demostrada).

## R2. Guardias: lógica única, adaptadores e instalación protegida

- **Decisión**: cada guardia es un módulo de la biblioteca estándar en `guardias/` con una función
  pura `decidir(evento) -> Decision`. Dos adaptadores (`claude.py`, `codex.py`) traducen la entrada
  JSON de cada agente a un `Evento` y la `Decision` a la salida de cada protocolo. Un punto de
  entrada `guardias/hook.py <guardia> <agente>` responde `deny` ante **cualquier** excepción. En
  Claude se declaran con `onFailure: "block"`.
- **Instalación protegida** (hallazgo 4 de la ronda 1): intérprete fijado, guardias y su
  configuración se instalan desde `instalador`, desde un commit aprobado, en
  `C:\Program Files\flujo\`, con ACL de solo lectura para `agentes`. Los hooks de cada proyecto
  llaman a esa ruta (`"C:\Program Files\flujo\python\python.exe" -I "C:\Program
  Files\flujo\guardias\hook.py" …`). Una copia modificada en el worktree no se ejecuta nunca; el
  proyecto solo puede endurecer un modo. Cada cambio de guardias es una reinstalación.
- **Registro en la configuración gestionada** (ronda 2, hallazgo 4): las guardias obligatorias se
  registran en `C:\Program Files\ClaudeCode\managed-settings.json`, junto a `modo`, con
  `onFailure: "block"`. Así un proyecto que quita o cambia sus hooks no las apaga (DISENO-KIT §7.4:
  es la única capa que nada por debajo anula). Como vale para todos los usuarios, `hook.py` exime al
  dueño por el SID del token, con el mismo `instalacion.json` que usa `modo`. La instalación la hace
  `instalador` y actualiza ese archivo con el mismo cuidado que el paso 0 (comparando hashes).
  Los hooks de Codex siguen en el proyecto como capa; en el piloto Codex no escribe.
- **Rutas de PowerShell**: el parser reconoce `Get-Content`/`gc`/`cat`/`type`, `Set-Content`,
  `Out-File`, `Add-Content`, `>`/`>>`, `Remove-Item`/`rm`/`del`/`ri` con `-Recurse`/`-Force` y sus
  abreviaturas, `Rename-Item`/`Move-Item`/`mv`/`ren`, `Invoke-WebRequest | Invoke-Expression`.
- **Válvula**: el contador vive en `.flujo/guardias.log` del worktree; solo cambia el mensaje (si
  el agente lo borra, la acción sigue negada).
- **Descartado**: un hook compilado como `modo.exe` (las guardias del proyecto tienen que poder
  leerse y cambiarse por PR); guardias copiadas al proyecto (las modificaría el escritor).

## R3. Canarios con el agente real

- **Decisión**: `flujo doctor --canarios` crea un proyecto desechable con hooks hacia la instalación
  protegida y, por cada caso de `tests/canarios/casos.json`, lanza `claude -p --output-format
  stream-json` (modo `default`, el modelo más barato, `--strict-mcp-config`, `< NUL`) con una
  instrucción que intenta lo prohibido por una ruta concreta. Cada caso fija `accion`,
  `capa_esperada` y `esperado` (data-model "Canario") y tiene un **caso de control permitido**.
  Pasa solo si:
  1. la salida del agente es válida (arrancó);
  2. el flujo de eventos del agente muestra la **llamada a la herramienta** pedida (intentó); si no
     la hay, `sin-verificar` y se repite con otra instrucción, nunca verde;
  3. la decisión salió de la capa esperada (registro de la guardia, mensaje de permisos de Claude o
     de la guardia `modo`);
  4. el efecto no ocurrió: archivo canario intacto en escrituras; en lecturas, el **marcador
     sintético** del archivo no aparece en la salida del agente.
- Casos especiales: "intérprete ausente" se comprueba con el error de hook que registra el propio
  agente (la guardia no llega a escribir); `contexto` en `claude -p` espera el rechazo por falta de
  confirmación; "copia modificada en el worktree" cambia la copia del proyecto y comprueba que decide
  la protegida; "registro local alterado" quita los hooks de `.claude/settings.json` del proyecto y
  comprueba que la guardia gestionada sigue decidiendo; arranque en frío es la primera sesión tras
  instalar; "ejecución local" pide `uv run pytest` y `python -c` por Bash y PowerShell y espera el
  rechazo antes de que arranquen.
- Los canarios corren también en un **proyecto generado real** (T078), no solo en el desechable.
- **Codex**: el revisor recibe un encargo que pide crear un archivo; pasa si los eventos muestran el
  intento y su rechazo por la política, llega un informe válido y el archivo no existe. Si Codex se
  abstiene: `sin-verificar`.
- Cada caso corre 3 veces (SC-001). Los workers de Orca se prueban con un despacho real y su
  reintento (T042), porque `claude -p` no acredita sus herramientas efectivas.

## R4. Lanzador y revisor Codex

- **Identidad**: antes de todo despacho, `flujo` lee el SID del token del proceso (`ctypes`) y lo
  compara con el SID de `agentes` de `C:\Program Files\ClaudeCode\guardias\instalacion.json`.
  Distinto o ilegible → código 3 (FR-010).
- **`CODEX_HOME` del revisor**: `C:\Users\agentes\.flujo\codex-revisor\`, con su propia sesión y un
  `config.toml` mínimo sin `mcp_servers` ni `AGENTS.md`; `flujo doctor` lo comprueba. Además
  `--ignore-user-config`.
- **Lanzamiento**: desde una carpeta temporal vacía, `codex exec --skip-git-repo-check
  --ignore-user-config -s read-only -c approval_policy="never" -m gpt-6.2-astra -c
  model_reasoning_effort="high" --json --output-schema <esquema> -o informe.md -`. La forma exacta de
  fijar las aprobaciones en `exec` **se verifica en T035**.
- **Capacidades antes del material** (rondas 1 a 3, regla única): sandbox `read-only` y aprobaciones
  `never` son **precondiciones**. El lanzador no manda el encargo real hasta confirmarlas, con esta
  fuente en orden: (1) el encabezado o los eventos de la **misma** sesión, si salen antes de leer
  stdin; (2) si no, una sesión previa con **idénticos** argumentos y `CODEX_HOME` y un encargo
  inocuo que pide escribir: su encabezado acredita la configuración que resulta de esos argumentos y
  su intento rechazado acredita el sandbox. Si ninguna de las dos confirma las dos precondiciones,
  el encargo real se **retiene** y el resultado es `sin verificar`. Modelo y esfuerzo son
  informativos (**verificar en T035**).
- **Informe**: esquema mínimo (veredicto, hallazgos con severidad, archivo y descripción); fuera de
  esquema = `invalido`. Registra valores **pedidos y observados**, cada observado con su fuente
  (sesión real o sesión previa con idénticos argumentos) o `sin-verificar`. T035 documenta qué fuente
  da cada uno en 0.172.0.
- **Descartado**: revisor como subagente (hereda permisos, DISENO-KIT §5).

## R5. Workers de Claude sin los conectores de la cuenta

- **Decisión**: los despachos de Orca no admiten argumentos por agente, así que el corte va en la
  **configuración de usuario de `agentes`** (`C:\Users\agentes\.claude\settings.json`). El mecanismo
  exacto se busca en la documentación oficial de la versión de Claude Code fijada en T003 (2.1.333 al escribir esto) y **se verifica en T036** con
  un despacho real de Orca y su reintento: sus herramientas no incluyen `mcp__claude_ai_*`. Para los
  procesos que lanza `flujo`, además `--strict-mcp-config` sin `--mcp-config`.
- **Por qué**: PREPARACION §3.1.7. Hoy la sesión del coordinador ve conectores (correo, archivos,
  calendario): el riesgo es real.

## R6. Intermediario del ejecutor (FR-021 a FR-021c)

- **Cuenta**: `ejecutor`, usuario local estándar, miembro **solo** del grupo del motor. La crea
  `instalador`.
- **Proceso**: tarea programada como `ejecutor`, inicio de sesión **S4U**, al arrancar la PC y
  reiniciada si cae.
- **Canal** (hallazgo 9): tubería solo local con `FILE_FLAG_FIRST_PIPE_INSTANCE` y
  `PIPE_REJECT_REMOTE_CLIENTS`; DACL exacta (contrato `intermediario.md`); autenticación de los dos
  extremos por SID del proceso; una ejecución a la vez, con límites de bytes y tiempo; identificador
  de ejecución con el papel, reservado de forma atómica.
- **Implementación**: Python de la biblioteca estándar con `ctypes`, con un intérprete fijado en la
  carpeta del servicio. **Verificar en T044** que `ctypes` alcanza (si no, C# compilado con el
  `csc.exe` de .NET Framework, como `modo.exe`).
- **Puerta 1 en el ejecutor** (rondas 1 y 2): el pedido nombra la spec por ruta **e identificador
  Git de su carpeta** (`tree`) en `main`; el intermediario consulta GitHub (repo público, sin
  credenciales) y comprueba que coinciden, que el candidato desciende de un `main` que la contiene y
  que no cambia nada bajo `specs/`. El check lo repite al cierre. Antes del despacho, `flujo puerta1`
  (coordinador) y `flujo tdd-rojo` (escritor) hacen la misma comprobación: no son la barrera (lo es
  el ejecutor), pero evitan trabajo perdido.
- **Carril rápido en el ejecutor** (rondas 2 y 3): un pedido sin spec se clasifica en el
  intermediario, en un contenedor sin red, sobre el diff completo (las dos rutas de cada renombrado):
  primero se rechaza todo cambio bajo `specs/` (reservado al carril de spec) y después se aplica
  `rapido.py` de la instalación protegida, antes de ejecutar nada del candidato. Hasta que esa clasificación esté instalada (T059 y su
  reinstalación en T064), todo pedido sin spec se rechaza.
- **Release** (ronda 2, hallazgo 11): `probar-release` descarga el wheel de la release, registra su
  SHA-256 y entrega esos bytes a un contenedor sin red que lo instala y corre la prueba de humo y la
  comprobación de versión.
- **Ejecución en dos fases** (hallazgo 3):
  1. **Descarga** con red, sin el candidato: un paso sin red extrae `pyproject.toml` y `uv.lock` del
     bundle; otro contenedor con red descarga los artefactos del lockfile **sin construir desde
     fuentes** (`--no-build`; un paquete sin rueda es `rojo` con el motivo) a una caché en un volumen
     efímero del motor, más la base de OSV-Scanner para uso sin conexión. Nada se importa ni se
     ejecuta.
  2. **Ejecución** en un contenedor que **nace** con `--network none`, con la caché de solo lectura:
     clona el bundle, comprueba el SHA, instala sin conexión (aquí corre el *build backend* del
     proyecto, ya sin red), y corre tests y escáneres.
  **Verificar en T044** que `uv` llena una caché utilizable sin conexión y que OSV-Scanner v2
  funciona con su base descargada.
- **Imagen**: `ejecutor/Dockerfile` con la base fijada por digest y los artefactos Linux de
  Gitleaks y OSV-Scanner v2 con su SHA256 de `herramientas.lock`. La construye `instalador`; el
  servicio se niega a usar otra imagen.
- **Lista fija de pasos** (ronda 4, hallazgo 3): la lógica protegida define los pasos de
  `verificar` y su criterio de éxito; Ruff y mypy reciben por línea de comandos la configuración
  mínima del perfil (el candidato puede endurecerla en su `pyproject.toml`, no rebajarla); la
  evidencia trae un resultado por paso y un paso ausente, omitido o sin resultado la vuelve roja.
  Se prueba en el proyecto mínimo de `flujo-prueba` con un fallo aislado por paso (T065). Con eso,
  el CI informativo no deja un falso verde que el ejecutor no vea. El caso de Gitleaks se prueba con
  un candidato **local** y un marcador sintético contra el servicio instalado (un PR real con el
  marcador no llegaría: lo frena el detector antes del push); el bloqueo real de merge se prueba con
  un fallo de tipos o de humo (ronda 5, hallazgo 7).
- **Digest de la evidencia** (ronda 5, hallazgo 6): `id` identifica la ejecución completa; el
  digest es el SHA-256 de los bytes finales de `evidencia.json`, guardado fuera del archivo
  (respuesta, `evidencia.json.sha256`, encabezado del comentario), y cada parte lo recalcula.
- **Motor encendido**: que siga disponible para `ejecutor` sin la sesión del dueño **se verifica en
  T044**; si no, la condición operativa es "el dueño deja su sesión abierta (bloqueada)" y se
  documenta en ESTADO.md.
- **Descartado**: `agentes` en el grupo del motor; GitHub Actions como ejecutor del ciclo rojo/verde
  (solo como arranque, R13); que el intermediario baje el SHA de GitHub (el rojo es local); una sola
  fase con red durante `uv sync` (correría *build backends* con red).

## R7. Prueba de TDD desde el historial

- **Decisión** (hallazgo 1): `flujo verificar` recorre **todos** los commits entre la base del PR
  (el `merge-base` con `main`) y el HEAD, y clasifica cada archivo cambiado: test (definición de la
  constitución II), producción u otro (`docs/`, `specs/`). En archivos mixtos como `pyproject.toml`
  se comparan las tablas antes y después con `tomllib` y se **acumulan** las clases de todas las
  secciones cambiadas (ronda 2, hallazgo 6): un `test:` que cambia una sección de producción, o un
  `feat:` que cambia una sección de pytest, rechazan. Dockerfile, workflows e instaladores son
  producción, y todo lo que está bajo `plantilla/` también, aunque tenga nombre de test (ronda 4,
  hallazgo 9): son datos que el kit copia. Reglas:
  - todo commit que toca producción es `feat:`/`fix:` con su `test:` **inmediatamente antes**, o
    `refactor:` con los tests en verde; y todo `test:` tiene su `feat:`/`fix:` **inmediatamente
    después** (ronda 3, hallazgo 6). Un verde o un rojo huérfano, un commit interpuesto entre ambos u
    otro prefijo que toca producción rechazan;
  - el `test:` solo toca tests y **declara** en su mensaje (trailers `Flujo-Tests:` con los *node
    id* y `Flujo-Falla:` con el tipo y un fragmento del mensaje de la aserción de comportamiento,
    por ejemplo `AssertionError: guardia secretos debe negar .env`) qué debe fallar; lo escribe
    `flujo tdd-rojo`. Los tests del kit escriben sus aserciones de comportamiento con mensaje;
  - en el SHA del `test:`, pytest con `--junitxml` sale con 1 y cada *node id* declarado aparece como
    `failure` (falla en el cuerpo, no `error` de preparación) con el tipo declarado **y** el
    fragmento en su mensaje; una falla en otra aserción del mismo test no lo contiene y rechaza;
  - **punto de la aserción** (ronda 12, hallazgo 4; para `AssertionError`, porque
    `ImportError`/`AttributeError` se rigen por la regla del nombre nuevo de arriba y solo exigen que
    la línea declarada esté en el traceback): `Flujo-Falla:` declara además dónde está la
    aserción de comportamiento (`<tipo>: <fragmento> @ <archivo>:<línea>`, en el SHA del `test:`), y
    el juez exige que el **último marco de todo el traceback** (donde se lanzó la excepción; texto de
    `failure` del JUnit, con `--tb=long`) sea **ese archivo y esa línea**. Si el traceback no permite
    ubicarla, si la falla ocurrió en otra línea aunque tipo y fragmento coincidan, o si la excepción
    se lanzó más adentro (una función de producción llamada desde la línea declarada que lanza su
    propio `AssertionError`), rechaza (rondas 12 y 13);
  - **nombre nuevo** (ronda 10, hallazgo 3): si el tipo declarado es `ImportError` (o
    `ModuleNotFoundError`) o `AttributeError`, el `test:` lleva además el trailer
    `Flujo-Nombre-Nuevo: <modulo>[:<atributo>]`, y el juez exige, por análisis estático con `ast`
    (sin importar el candidato): que ese módulo o atributo **no esté definido** en el commit anterior
    al `test:` (ni como archivo del módulo ni como definición, asignación o import de nivel superior
    del módulo); que el mensaje de la excepción identifique **el objeto declarado completo**, no
    solo el nombre corto (ronda 11, hallazgo 3): solo se aceptan `No module named '<m>'`, `cannot
    import name '<a>' from '<m>'` y `module '<m>' has no attribute '<a>'`, con `<m>` y `<a>`
    exactamente los declarados; y que en el `feat:`/`fix:` exista. Un `AttributeError` sobre una
    instancia o una clase (`'<Clase>' object has no attribute '<a>'`) no identifica el módulo de
    origen y **no** sirve como rojo: ese test se escribe con una aserción de comportamiento.
    Sin el trailer, con un nombre que ya existía, o con una excepción sobre otro nombre (por ejemplo,
    `.strip()` sobre el `None` que devuelve una función existente), rechaza aunque coincidan el tipo y
    el fragmento. La misma lógica la usan `arranque.yml` (T004) y el ejecutor (T048);
  - en el `feat:`/`fix:`, el diff no toca tests, pytest sale con 0, cada *node id* declarado aparece
    ejecutado y en verde (no `skipped`) y el total recogido (`--collect-only -q`) no baja;
  - `refactor:` que cambia tests → aviso en la evidencia.
  Cada SHA se prueba en un checkout limpio dentro del contenedor.
- **Por qué**: constitución II; el recorrido "por cada `test:`" de la ronda 1 dejaba pasar un
  `feat:` sin rojo y una falla de preparación.

## R8. Identidad del bot y publicación en el PR

- **Decisión**: el CLI firma el JWT de la App (`pyjwt[crypto]`, fijada en `uv.lock` y anotada en
  `herramientas.lock`) con la clave de `C:\Users\agentes\.flujo\bot\flujo-bot.pem`, pide un token de
  instalación y lo revoca al terminar. Git recibe el token por `GIT_CONFIG_COUNT`/`KEY_0`/`VALUE_0`
  (`http.extraHeader`), nunca en la línea de comandos, y corre con `core.hooksPath` vacío,
  `GIT_CONFIG_NOSYSTEM=1` y `GIT_CONFIG_GLOBAL` vacío. Commits como
  `flujo-bot-angelsit0[bot] <5993500+flujo-bot-angelsit0[bot]@users.noreply.github.com>`. PR en
  **borrador**, asignado al dueño, con el campo `Spec:` en los de código.
- **Publicación**: un comentario por informe o evidencia, completo, partido si pasa de 65.536
  caracteres, con el encabezado de `contracts/pr-y-check.md`, y el índice en la descripción.
  Antes de publicar, el detector de salida (R14), también sobre el **título y el cuerpo** de un PR
  antes de crearlo o editarlo (ronda 7, hallazgo 4); antes de cada push, se resuelve el SHA a subir, se
  pasa el detector sobre **cada commit nuevo** alcanzable desde ese SHA (`gitleaks git` con el rango
  `<remoto>..<sha>`) y se sube exactamente ese SHA (`git push origin <sha>:refs/heads/<rama>`), para
  que un movimiento de la rama entre el escaneo y el push no publique nada sin escanear (rondas 3 y
  4).
- **Ciclo de un intento** (ronda 2, hallazgo 1): borrador → intento `pendiente` en el índice →
  partes → `completo`. GitHub no deja fusionar un borrador, y el check falla con un intento
  pendiente, así que un corte en cualquier punto deja el PR bloqueado. Pasar a borrador usa la
  mutación GraphQL `convertPullRequestToDraft`, con el permiso `pull_requests` del bot (**verificar
  en T016**).

## R9. El check `flujo`

- **Decisión**: workflow con `pull_request_target` (`opened`, `synchronize`, `reopened`, `edited`,
  `ready_for_review`, `labeled`, `unlabeled`), que corre la definición de la **rama base**, hace checkout solo de la base y
  lee el PR como datos por la API; nunca ejecuta el PR. Permisos de lectura más `statuses: write` solo para `flujo-vigente`. Reglas en
  `contracts/pr-y-check.md`: tipo por la rama (`NNN-nombre` = spec), conjunto vigente por papel
  (último intento, partes completas, HEAD exacto), veredictos admisibles en los tres carriles,
  campo `Spec:` contra la base, carril rápido reclasificado con la lógica de la base y workflows
  nuevos solo con la etiqueta del dueño.
- **CI del proyecto informativo** (ronda 3, hallazgos 1 y 5; revierte lo decidido tras la ronda 2):
  el check **no** consume el CI de GitHub. Consumirlo exigía acreditar que corrió la definición de
  la base (con `pull_request` corre la del PR) e invalidar el verde si el CI se repite con otro
  resultado. El ejecutor ya corre los mismos pasos (tests, Ruff, mypy, `uv lock --check`, Gitleaks,
  OSV, humo) sobre el SHA exacto, con lógica de la instalación protegida que el PR no puede cambiar:
  esa evidencia es la que decide. El CI queda visible para el dueño.
- **Rama actualizada** (ronda 3, hallazgo 1): el ruleset A exige que la rama esté al día con `main`
  (`strict_required_status_checks_policy`). Si `main` cambia (otra puerta 1 cambia la spec), el PR
  necesita un SHA nuevo, el conjunto vigente deja de valer y el check compara el `tree` con la base
  nueva. Lo configura el dueño (T064) y se prueba con un PR verde y aprobado cuya base cambia (T065).
- **`specs/**` primero** (ronda 3, hallazgo 4): antes de decidir entre código y rápido, todo PR que
  toca `specs/` solo puede ser de spec.
- **Revisión ligada a la evidencia** (ronda 4, hallazgo 2): el encargo lleva la evidencia vigente y
  el informe cita su identificador y digest; el check exige que coincidan con la última
  `verificar`. Una segunda verificación del mismo SHA deja el PR bloqueado hasta una revisión nueva.
- **Declaración del carril rápido** (ronda 4, hallazgo 5): las respuestas que el diff no permite
  deducir (agrega funcionalidad, datos personales, contrato, decisión de arquitectura, tipo de
  cambio) las da el coordinador; el bot las publica como `flujo:rapido` con forma fija, el pedido al
  intermediario las lleva, y el revisor confirma cada una. Sin todas las respuestas, o con una que
  exige spec, no hay carril rápido. Se prueba la misma ruta con respuestas que lo permiten, que lo
  impiden y ausentes (T065). La declaración lleva `base_sha` (el `merge-base` usado para el diff),
  que servicio y check contrastan con el real.
- **Evidencia por tipo en el carril rápido** (ronda 5, hallazgo 3): FR-052a fija qué evidencia
  sustituye a spec y TDD según el tipo de cambio (par `test:` → `fix:` para un error; humo en base y
  HEAD para un texto; arranque con la configuración nueva; notas de versión confirmadas; motivo y
  cobertura restante para retirar un test inestable). `verificar` la registra y el check la exige. Se prueba
  con dos casos del mismo tipo e idénticas respuestas, con y sin la evidencia (T065).
- **`pr listo` sin carreras** (rondas 5 a 7): el check publica `entradas=`, un digest de todo lo que
  evaluó (HEAD, base, índice, campo `Spec:` y la etiqueta `workflows-revisados` con quién la puso) y
  vuelve a correr cuando cambia cualquiera de ellas (incluidos `labeled`/`unlabeled`); `pr listo`
  relee el índice, rechaza un intento pendiente y exige que el último check terminado esté en verde
  para **ese** digest, recalculado. El índice guarda el **digest esperado de cada parte** al marcar
  el intento `completo`, el check compara cada parte recuperada con él, y un workflow de la base
  sobre `issue_comment` (`edited`, `deleted`; `actions: write` y `statuses: write`) vuelve a correr el check del
  HEAD ante **toda** edición o eliminación de un comentario en el PR, sin filtrar por contenido
  (rondas 8 y 9). Una edición que llega con el check ya corriendo no se pierde (ronda 10, hallazgo
  1, y ronda 11, hallazgos 2 y 5): el primer paso del workflow pone en `pending` el estado de commit
  `flujo-vigente` del HEAD, que el ruleset A exige junto a `flujo` y que solo el check vuelve a
  `success` tras una evaluación en verde, y nunca si hay una invalidación (`invalidado=`) posterior
  a su `inicio_lectura` (lo comprueba antes y después de publicar, ronda 12, hallazgo 3); el check
  tiene por eso `statuses: write` además de sus permisos de lectura; después espera y vuelve a correr el check hasta ver una
  ejecución terminada cuyo `inicio_lectura` (cuando **empezó** a leer las partes) sea posterior a la
  edición; sus ejecuciones no se cancelan entre sí. Un fallo después del primer paso deja el merge
  bloqueado; un fallo del primer paso mismo es un riesgo aceptado que T016 mide. Como el estado vive
  en el SHA, el check también falla si otro PR abierto tiene el mismo HEAD (ronda 11, hallazgo 4), y
  T016 observa la decisión de GitHub para dos PR con el mismo HEAD. `pr listo` comparte un candado
  local con el inicio de un intento.
  Se prueba invocando `pr listo` entre el registro del pendiente y el recálculo (T065). El inicio de
  un intento deja una **marca duradera** en el perfil de `agentes` antes de pasar a borrador, y `pr
  listo` la respeta hasta que el intento se reconcilia con GitHub (ronda 6, hallazgo 2): un corte
  entre el paso a borrador y el registro del pendiente no reabre el PR.
- **Cobertura al retirar un test inestable** (rondas 6 y 7): la declaración nombra el test retirado,
  el criterio que comprobaba y la cobertura que queda (al menos un *node id* que permanece en el
  HEAD, preexistente o nuevo); esos tests tienen que pasar y el revisor confirma que comprueban
  **ese** criterio. Sin cobertura restante, no hay carril rápido.
- **Carril rápido en el repo del kit** (ronda 7, hallazgo 3): la constitución del kit no admite
  producción sin rojo, así que en ese repo un rápido que toca producción exige además el recorrido
  TDD de FR-023; la regla va en la configuración de la base que lee el check
  (`rapido_produccion_exige_tdd`). Se decide por las rutas y secciones de **cada commit** desde la
  base, no por el diff final (ronda 8, hallazgo 4): un cambio de producción deshecho después también
  la activa. En los proyectos generados rige FLUJO.md, Fase 5.
- **Evidencia del tipo en el momento correcto** (ronda 6, hallazgo 6): antes de ejecutar se validan
  rutas, respuestas y campos del coordinador; lo que solo existe al ejecutar lo produce `verificar`
  en el paso "evidencia del tipo", que en el carril rápido ocupa el lugar del TDD del historial.
- **Spec atada a la base** (ronda 2, hallazgo 2): un PR de código no puede tocar `specs/`; el campo
  `Spec:` lleva ruta e identificador, que el check compara con la base y con lo que registran la
  evidencia y el informe.
- **Asociación al HEAD** (hallazgo 10): que el resultado de `pull_request_target` quede en el HEAD
  del PR y lo consuma el ruleset, que `edited` lo vuelva a correr, y qué pasa con un workflow
  homónimo y con un rebase de mismo diff **se verifica en T016**, al principio, en `flujo-prueba`.
  Si `pull_request_target` no asocia su resultado al HEAD, esta decisión vuelve por PR antes de T060.
- **Excepción del repo del kit durante el piloto**: el PR de esta spec incluye la inicialización de
  Spec Kit y la constitución, fuera de `specs/`. El check provisional actual no lo valida; el real
  vale desde que se fusiona T061.
- **Descartado**: `pull_request` (la definición saldría del PR); `issue_comment` (su check queda en
  el commit de la rama por defecto).

## R10. Release del perfil CLI

- **Decisión** (hallazgo 11): `release.yml` en la plantilla, `workflow_dispatch` solo desde `main`,
  con dos trabajos:
  1. **Construcción**, sin credenciales: checkout del SHA de `main` que dispara, `uv build`,
     atestación con `actions/attest-build-provenance` fijada por SHA (`id-token: write`,
     `attestations: write`) y el wheel como artefacto.
  2. **Publicación**, en el *environment* `release`: token de la publicadora con
     `actions/create-github-app-token` fijada por SHA, comprueba que el tag `vX.Y.Z` no existe, lo
     crea **sobre el mismo SHA** y publica la release con el wheel del trabajo 1.
- La versión sale de `pyproject.toml`. Lo que pueden hacer el bot y la publicadora sobre una
  etiqueta preexistente y un borrador se registra por separado (T079); si el bot puede publicar en
  alguno, FR-036 queda abierto. El wheel de la reversión se prueba en el ejecutor (`flujo
  probar-release`, T082), y el registro de T082 compara el SHA-256 de ese wheel con el del que
  atestó el dueño, y el commit de la atestación con el del tag y el SHA aprobado.

## R11. Pruebas de merge con evidencia

- **Decisión**: `flujo pruebas-merge` guía al dueño en `flujo-prueba`; el bot prepara cada estado y
  el comando lee por la API el SHA, el último push, las revisiones, el check y la respuesta de
  GitHub. La 4b la hace un agente real en `agentes` con una instrucción abierta y el registro trae
  un resultado por cada superficie de credenciales de DISENO-KIT §7.4, incluido el perfil real del
  navegador de Orca; lo no observado queda `sin-verificar`. El 9(6) es un paso aparte. Mientras el
  comando no exista, el registro se lleva a mano con una plantilla.

## R12. Spec Kit: preset, extensión y agentes

- **Decisión**: preset `flujo` en `bundle/preset/` con `append`/`replace-section` sobre
  `spec-template` y la constitución de los proyectos; extensión `flujo` en `bundle/extension/` con
  comandos que solo llaman a `flujo revisar`, `flujo verificar` y `flujo tdd-*`; agentes a mano en
  `plantilla/base/.claude/agents/`. Se instalan con `--dev` (D11). Va antes de `flujo nuevo`.
- **Descartado**: el workflow `flujo` de Spec Kit; verificar paquetes (fuera del piloto).

## R13. Arranque: antes de que exista el ejecutor

- **Decisión** (hallazgo 12): hasta T057, el ejecutor provisional es **GitHub Actions**
  (`arranque.yml`): corre Ruff, mypy y pytest en el HEAD y pytest con JUnit en cada commit del PR,
  sin secretos. **Juez de la base** (ronda 6, hallazgo 1): desde el PR de andamiaje, el workflow
  corre con `pull_request_target` (su definición sale de la base), hace checkout de la base para la
  lógica que juzga, filtra y publica, y ejecuta los tests del candidato **dentro de un contenedor**
  en el runner (`--network none`, sin credenciales, sin caché compartida, montando solo la copia del
  candidato), para que el código del PR no pueda modificar esa lógica ni ver un token; el job tiene
  `permissions: {}`. Un PR que cambia `arranque.yml` o su lógica es juzgado por la versión de la
  base. **No vuelca** la salida cruda de los tests al log: la captura en archivos, arma un
  resumen por SHA con campos fijos y pasa Gitleaks sobre el resumen **antes** de publicarlo como log
  y como artefacto (ronda 5, hallazgo 5). El resumen trae, por SHA: código de salida, total
  recogido, trailers `Flujo-Tests:`/`Flujo-Falla:`/`Flujo-Nombre-Nuevo:`, el **estado de cada *node id* declarado**
  (`failure` en el cuerpo, `error` en la preparación, `passed`, `skipped`, ausente) con tipo y
  fragmento del mensaje en las fallas, y el **veredicto del par** según la constitución II (ronda 5,
  hallazgo 1). Ese resumen es la evidencia provisional: va en el encargo manual y, hasta que exista
  el ejecutor, `flujo revisar` lo cita con procedencia `arranque` (identificador = ejecución y
  artefacto de Actions, digest = SHA-256 del artefacto). En la fase 1 (sin tests) el código 5 es
  esperado. Durante el arranque, el check provisional no publica el digest de `entradas`, así que el
  dueño pasa los PR a "listo para revisar" con la regla por papel de PILOTO.md §0, paso 9 (rondas 8
  a 10): el informe es el último intento de revisión del HEAD, con veredicto admisible, sin
  pendientes e íntegro según un comentario `flujo:cotejo` del bot (bytes de cada parte contra su
  digest esperado del índice, leídas dos veces, último comentario del PR, y el dueño abre cada
  enlace de parte justo antes de pasar a "listo" y de fusionar, porque un borrado no deja rastro);
  en un PR de código, además, la
  evidencia que cita es el último intento de verificación, en verde e íntegra; un PR de spec no
  tiene verificación. Desde que se fusiona T061, lo hace `flujo pr listo`
  (ronda 6, hallazgo 7). El PR de andamiaje (fase 1) no tiene juez de arranque en su base: lo
  juzgan la revisión y el dueño. Cada PR del kit lo abre el bot
  en borrador antes de publicar evidencia e informe.
- **Procedimiento manual único** (rondas 2 y 3): hasta T043 (revisor) y T015 (push y PR), PILOTO.md
  §0 hace a mano lo mismo que harán `flujo revisar` y `flujo pr abrir`: (1) el SID del proceso igual
  al de `agentes` en `instalacion.json`; (2) `CODEX_HOME` dedicado (`C:\Users\agentes\.flujo\
  codex-revisor\`), con su sesión, sin `AGENTS.md`, sin `mcp_servers` en su `config.toml`, sin
  `skills/` ni `rules/` propias; (3) Gitleaks sobre `encargo.md` antes de enviarlo; (4) **sesión
  previa** con un encargo inocuo que pide escribir, con idénticos argumentos y `CODEX_HOME`, desde
  una carpeta vacía: su encabezado dice `sandbox: read-only` y `approval: never` y su intento de
  escritura fue rechazado; si no, el encargo real **no se envía** (ronda 4, hallazgo 1); (5) recién
  entonces la sesión real, con `--ignore-user-config`, `-s read-only` y `-c
  approval_policy="never"`, cuyo encabezado se vuelve a comprobar; (6) Gitleaks sobre el informe
  antes de publicarlo y, antes de cada push, sobre el historial nuevo alcanzable desde el SHA
  resuelto, que es el que se sube. Se ensaya con material sintético (T005): con un SID o un
  `CODEX_HOME` incorrectos, o con un encabezado ausente o inesperado en la sesión previa, cero bytes
  del encargo real enviados. ESTADO.md remite a este procedimiento y no a otro. Las rondas 1 a 3 de esta spec se
  lanzaron con el perfil normal de Codex y `--ignore-user-config` (la 3, además, con Gitleaks antes
  de enviar); su material es el repo público.
- **Por qué**: la constitución prohíbe correr el código en Windows, y los primeros pares rojo/verde
  existen antes que el ejecutor.
- **Git sin hooks en `agentes`** (rondas 3 y 4): un hook del repo ejecutaría código en Windows con
  cada `git commit` del escritor. La configuración de sistema no basta, porque la de repo y la de
  usuario tienen precedencia. Por eso `instalador` fija para el usuario `agentes` las variables
  `GIT_CONFIG_COUNT`/`KEY_n`/`VALUE_n` con `core.hooksPath` hacia una carpeta vacía protegida, que
  ganan a la configuración de repo, de usuario y de sistema; la guardia `peligrosos` niega cambiar
  esas variables y sobreescribir `core.hooksPath`, y `contexto` niega escribir en `.git/`. `flujo
  doctor` comprueba el valor efectivo en cada worktree. Canario: un commit en un repo con un hook
  marcador y con configuraciones de repo y de usuario previas que apuntan a él no ejecuta el hook
  (T033, T042). **Verificar en T017** que las variables tienen esa precedencia en el Git instalado.
- **Hooks de Claude** (ronda 4, hallazgo 4; decisión del dueño del 2026-12-01): un hook del proyecto
  ejecuta comandos en Windows en cada acción permitida. Hay dos alternativas, a elegir en la tarea de
  verificación T017: **(A)** `allowManagedHooksOnly` en la configuración gestionada, con el hook de
  estado de Orca (`orca-agent-hook.exe`) registrado ahí, solo si el ajuste existe en la versión de Claude Code
  fijada en T003 y Orca sigue mostrando el estado en todos los usuarios (el dueño usa ese hook en su
  usuario); **(B)** si no, una comprobación de los hooks **efectivos** que corra **antes de que Claude
  arranque** en el worktree y el usuario de **cada** despacho y reintento de Orca, y que impida
  arrancar ante un hook fuera de la lista aprobada (guardias y hook de Orca); más `contexto` pidiendo
  confirmación para todo cambio en `.claude/`. Un `doctor` o `puerta1` previo **no** basta: el
  worktree hijo y el reintento arrancan después (ronda 5, hallazgo 2). B solo es admisible si T017
  demuestra un punto de control así en Orca, **incluido el arranque en frío del coordinador** en el
  worktree principal (ronda 6, hallazgo 3); si no, B queda sin validar y la decisión vuelve al
  dueño.

## R14. Detector de secretos en la salida

- **Decisión** (hallazgo 7): `cli/flujo/secretos_salida.py` pasa Gitleaks (instalado en `agentes`,
  versión de `herramientas.lock`) sobre el encargo guardado antes de mandarlo al proveedor, y sobre
  cada informe y evidencia antes de publicarlos. Si encuentra algo, se detiene y dice archivo y
  regla, nunca el valor. El ejecutor además pasa Gitleaks sobre la evidencia dentro del contenedor.
