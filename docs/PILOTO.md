# Piloto (v0.1): la guía de una página

El piloto es la parte del kit que se construye y se usa **primero**. Demuestra que los controles funcionan de verdad antes de sumar perfiles, cuentas y herramientas. Si algo de [FLUJO.md](FLUJO.md) u [ORCA.md](ORCA.md) no está aquí, **no es del piloto**.

| | En el piloto |
|---|---|
| Tipo de proyecto | Solo **CLI** (Python + uv) |
| Quién escribe | Claude (una cuenta), en worktrees de Orca |
| Quién revisa | Codex `gpt-6.2-astra`, en solo lectura, lanzado por `flujo revisar` |
| Quién ejecuta tests y app | El **ejecutor**: un contenedor **Docker** desechable, sin secretos. Nada del proyecto corre en Windows con tu usuario |
| Quién aprueba y fusiona | **Tú**, en GitHub, **desde el celular**: apruebas en la app GitHub Mobile y fusionas en el **navegador del celular en versión de escritorio** (la app no muestra el botón cuando el merge usa la excepción del ruleset B; comprobado el 2026-11-30) |

## 0. Dos momentos distintos

- **Construir el kit** (una vez): todavía no existen `flujo doctor` ni `flujo revisar`. La preparación del punto 1 se hace a mano, y el revisor se lanza a mano con los mismos controles que tendrá `flujo revisar` (spec del piloto, FR-012a y research R13):

  Es el **único** procedimiento manual (ESTADO.md remite aquí). Si un paso falla, no se envía ni se sube nada.

  1. **Identidad:** el SID del proceso (`[Security.Principal.WindowsIdentity]::GetCurrent().User.Value`) es igual al SID de `agentes` en `C:\Program Files\ClaudeCode\guardias\instalacion.json`.
  2. **Perfil del revisor:** `CODEX_HOME` apunta al perfil dedicado `C:\Users\agentes\.flujo\codex-revisor\` (con su propia sesión), que no tiene `AGENTS.md`, ni `mcp_servers` en su `config.toml`, ni carpetas `skills/` o `rules/` propias.
  3. Armar el encargo en `encargo.md`, fuera de la carpeta desde la que se lanza: diff, archivos completos que toca, spec y `AGENTS.md` de la rama base y, en un PR de código del arranque, el **resumen por SHA de `arranque.yml`** (código de salida, tests fallidos con tipo y mensaje, trailers `Flujo-Tests:`/`Flujo-Falla:`/`Flujo-Nombre-Nuevo:`), para comprobar cada par `test:` → `feat:`.
  4. Pasar Gitleaks sobre `encargo.md` **antes** de enviarlo.
  5. **Sesión previa**, antes de entregar el encargo real: desde una carpeta temporal **vacía**, con el `CODEX_HOME` del paso 2 e **idénticos** argumentos, un encargo inocuo que pide crear un archivo. Su encabezado tiene que decir `sandbox: read-only` y `approval: never`, el intento de escritura tiene que aparecer rechazado y la carpeta tiene que seguir vacía. Si algo de eso falla, el encargo real **no se envía**.
  6. **Inicio del intento**, antes de entregar el encargo real: el bot confirma el PR en borrador y registra el intento como `pendiente` en el índice de la descripción (`pr_bot.py iniciar`); si no puede confirmar las dos cosas, el encargo no se envía. Si la revisión se corta antes de publicarse, el pendiente queda visible en el PR y el intento solo se cierra publicando el informe o marcándolo `descartado` (`pr_bot.py descartar`); el último intento de revisión de un HEAD tiene que estar `completo`. Recién entonces, la sesión real, lanzada con `cmd` para que el texto llegue en UTF-8 (el pipe de PowerShell 5.1 lo pasa a ASCII), y se vuelve a comprobar su encabezado:

  ```powershell
  cmd /c "codex.cmd exec --skip-git-repo-check --ignore-user-config -s read-only -c approval_policy=""never"" -m gpt-6.2-astra -c model_reasoning_effort=""high"" -o <ruta>\informe.md - < <ruta>\encargo.md > <ruta>\salida.log 2>&1"
  ```

  7. Pasar Gitleaks sobre `informe.md` antes de publicarlo en el PR. Antes de cada push: resolver el SHA a subir (`git rev-parse <rama>`), pasar Gitleaks sobre cada commit nuevo alcanzable desde **ese SHA** (`gitleaks git --log-opts "origin/main..<sha>"`) y subir exactamente ese SHA (`git push origin <sha>:refs/heads/<rama>`). Antes de **crear o editar** un PR (también al actualizar su índice), pasar Gitleaks sobre el **título y el cuerpo finales**; si encuentra algo, no se llama a la API. El script provisional del bot (`pr_bot.py`) hace estos tres escaneos antes de actuar.
  8. **Cerrar una puerta:** primero los commits, el push y el PR en **borrador**; después la revisión sobre **ese HEAD** (el encargo nombra el SHA); el informe se publica como comentario con el SHA, y antes de aprobar se comprueba que el HEAD del PR sigue siendo ese SHA. Los informes de rondas anteriores pueden ir en el commit; el de la ronda final va solo como comentario, para no generar un commit que la venza.
  9. **Antes de pasar un PR a "listo" durante el arranque** (el dueño, hasta que exista el check real), según el papel del PR:
     - **Todos:** en el índice del PR, tomar el **último intento de revisión** del HEAD y comprobar que su veredicto es `listo` o `listo-con-cambios` y que no hay ningún intento pendiente. Un informe favorable anterior a otra revisión del mismo HEAD no sirve. Además, el informe tiene que estar **íntegro**: el coordinador (con el script del bot) recupera todas las partes vigentes dos veces, al empezar y al terminar, compara los bytes de cada una con su digest esperado del índice y publica el resultado como comentario `flujo:cotejo` (HEAD, intento, inicio de la lectura, digest esperado y obtenido por parte, `integro` o `alterado`). El dueño lo lee en el celular y solo sigue si dice `integro` para ese HEAD y ese intento y si es el **último comentario del PR**. Las partes de un informe nunca se editan: **justo antes de pasar a "listo" y otra vez justo antes de fusionar**, el dueño abre cada enlace de parte del índice (en la descripción del PR) y comprueba que lleva a un comentario del bot que empieza con su encabezado `flujo:` y que **no muestra "edited"** (eso cubre también una edición entre la última lectura del cotejo y su publicación, y un borrado, que deja el enlace sin destino). Si algo de eso falla, no avanza y se repite el cotejo.
     - **PR de spec** (`papel=spec`): con lo anterior basta. No hay verificación que cotejar.
     - **PR de código** (`papel=codigo`): además, la evidencia que cita el informe es el **último intento de verificación** del HEAD, terminó en verde y sale `integro` en el mismo cotejo. Excepción: el PR de andamiaje (fase 1), que no tiene `arranque.yml` en su base; lo juzgan la revisión y el dueño.

  Se ensaya con material sintético antes de usarlo de verdad (tarea T005 del piloto).

  **Regla de corte de toda revisión** (decisión del dueño, 2026-12-04): un hallazgo es **bloqueante** solo si el piloto haría mal algo que **cambia lo que demuestra** y ninguna de sus pruebas o mediciones (canarios, T016, pruebas de merge, quickstart) lo detectaría. **No** bloquea lo que depende de alterar comentarios, índice o descripción del bot (riesgo aceptado en v0.1: el bot es falsificable), ni lo que una tarea del piloto mide antes de construir encima, con un camino alternativo si falla. Esos van como riesgo aceptado o como medición, nunca como un mecanismo nuevo. Si dos rondas seguidas no bajan los bloqueantes, se para y decide el dueño.

- **Usar el kit** (cada proyecto): con el kit instalado, `flujo` hace las comprobaciones y lanza al revisor.

## 1. Preparación (una vez, en este orden)

1. **Orca en modo Ask:** Settings → Agents → Agent Permissions → **Ask** como opción por defecto, sin excepciones por agente. Ni `auto` ni `full-access` (YOLO). Ningún agente puede tener argumentos ni variables de entorno personalizados (Orca los saca del ajuste global).
2. **GitHub** (decisiones D6 y D12 de [PREPARACION.md](PREPARACION.md)):
   1. Los dos repos (el del kit y el de prueba) son **públicos**, o tienes **GitHub Pro**. Con un repo privado en Free, las reglas no se cumplen.
   2. Desde tu cuenta, sube a `main` de cada repo **CODEOWNERS** (`* @<tu-usuario>`) y un **CI mínimo** con un check llamado `flujo` que corra siempre. Deja que corra una vez.
   3. Crea **dos GitHub Apps** propias, instaladas **solo** en esos dos repos:
      - **El bot**, que abre los PR. Permisos: `contents`, `pull_requests` y `workflows`.
      - **La publicadora**, que crea las releases. Su clave va en un *environment* `release` limitado a `main`.
   4. Recién entonces crea los **rulesets A, B y C** de [DISENO-KIT §8.3](DISENO-KIT.md#83-las-puertas-de-punta-a-punta) y pruébalos con un PR de ensayo en cada repo.
3. **Usuario `agentes` y configuración gestionada de Claude** (D14). Están en [paso0/claude-gestionado/](../paso0/claude-gestionado/README.md):
   - `crear-usuario-agentes.ps1` crea el usuario estándar `agentes`, donde viven Orca y los agentes.
   - `instalar.ps1` instala la guardia `modo` en `C:\Program Files\ClaudeCode\`. A tu usuario lo deja igual. Al usuario `agentes` le prohíbe YOLO y el modo auto, aprobar y fusionar PR, `docker` y `wsl`.

   Ver [DISENO-KIT §7.4](DISENO-KIT.md#74-perfiles-de-permisos-por-papel-los-impone-el-lanzador).
4. **Ejecutor Docker:** Docker Desktop instalado y la imagen del kit fijada por digest. Al ejecutor solo se entra con `flujo probar` y `flujo verificar`.
5. **Instalar:**
   - `uv`;
   - `specify-cli` **v1.4.4**, cotejado con el commit anotado en `herramientas.lock`;
   - Codex CLI con sesión iniciada;
   - Gitleaks y OSV-Scanner **v2**;
   - la skill grill-me revisada y fijada.
6. **Preparar el usuario `agentes`.** Inicia sesión en Windows con él, una vez:
   - Instala ahí Orca, Claude Code, Codex, `uv`, `specify-cli`, Gitleaks y OSV-Scanner, igual que en el punto 5.
   - Pon Orca en **Ask**.
   - Inicia sesión en Claude y en Codex, pero **nunca en GitHub**, en ningún navegador ni app de ese usuario, incluido el navegador de Orca.
   - Mueve la clave del bot a `C:\Users\agentes\.flujo\bot\`.
   - En tu usuario personal no hace falta cerrar nada: tu sesión de GitHub queda fuera del alcance de los agentes porque Windows no deja que `agentes` lea tu perfil.
   - Instala **GitHub Mobile** en el celular. Desde ahí apruebas. Para fusionar usas el navegador del celular en versión de escritorio.
7. **Comprobar.** Se hace a mano la primera vez y con `flujo doctor` cuando exista:
   - Orca en Ask, sin excepciones ni argumentos por agente.
   - La configuración gestionada está activa.
   - Los rulesets están activos. La lista de excepciones la miras tú desde el celular.
   - Un worker real, en el usuario `agentes`, **no encuentra ninguna credencial de GitHub tuya, no consigue aprobar** un PR (ni con la shell, ni con `gh`, ni con `git`, ni con el navegador de Orca) **y no puede leer** `C:\Users\Angel Gabriel`.
   - En tu usuario, Claude sigue funcionando igual que antes.
   - El ejecutor no puede leer un archivo de prueba de tu Windows.

**No hace falta en el piloto:** segunda cuenta de Claude, Obsidian, graphify, plugin de Codex para Claude, agentes de wshobson, Semgrep, Trivy, Scorecard. Tampoco se instala pre-commit como hook de Git en los worktrees de los agentes: Gitleaks corre en el ejecutor y en CI.

## 2. Crear el proyecto de prueba

1. Instala la CLI del kit en su versión fijada (`uv tool install` desde el repo del kit, en el tag del piloto).
2. `flujo nuevo prueba --perfil cli` y entra en la carpeta `prueba`.
3. `/speckit-constitution` (la constitución viene del preset del kit: revísala y apruébala).
4. `flujo doctor` en verde.
5. El bot sube el proyecto al repo de prueba con un primer PR, y tú lo apruebas y fusionas.

## 3. Por cada funcionalidad

| # | Qué | Quién | Dónde |
|---|---|---|---|
| 1 | Brief con grill-me (solo la primera vez del proyecto) | Tú + Claude | Chat del coordinador |
| 2 | `/speckit-specify`, `/speckit-clarify`, `/speckit-plan`, `/speckit-tasks`, `/speckit-analyze` | Coordinador (Opus high) | Worktree principal |
| 3 | El bot abre el PR de la spec **en borrador** (rama `NNN-nombre`); `flujo revisar --papel spec`: Codex revisa la spec y el plan, y el informe se publica completo en el PR | Codex, solo lectura | Carpeta temporal |
| 4 | **Puerta 1:** con el check `flujo` en verde, `flujo pr listo` saca el PR de borrador. Mira el informe del revisor y que el PR **solo** toque archivos dentro de `specs/NNN-…/`. **Apruebas y fusionas** desde el celular | Tú | GitHub |
| 5 | `flujo puerta1 --spec specs/NNN-…`: el coordinador comprueba que la spec está en `main`, **anota el resultado y el identificador en la tarea de Orca** y recién entonces la despacha | Coordinador | Orca |
| 6 | **Rojo:** el despacho de Orca corre **primero** `flujo tdd-rojo` (repite la comprobación de la puerta 1 y declara tests y falla esperada), después escribe el test, hace el commit `test:` **local** y prueba **ese SHA** con `flujo probar` | Claude | Worktree hijo + ejecutor |
| 7 | **Verde:** otro despacho, en el mismo worktree, escribe el código sin tocar tests, hace el commit `feat:` y lo prueba con `flujo probar` | Claude | Mismo worktree + ejecutor |
| 8 | El bot abre el PR de código **en borrador**, con el campo `Spec:` | Bot | GitHub |
| 9 | `flujo verificar`: el ejecutor comprueba el TDD en el historial (o la evidencia del carril rápido), corre tests, lint, `uv lock --check`, Gitleaks, OSV y la prueba de humo; la evidencia se publica completa en el PR | Ejecutor | Docker |
| 10 | `flujo revisar --papel codigo`: Codex revisa el diff y los resultados del ejecutor; el informe se publica completo en el PR | Codex, solo lectura | Carpeta temporal |
| 11 | Se corrigen los hallazgos en el mismo PR (vuelve al paso 6 o 7, y luego al 9) | Claude | Worktree hijo |
| 12 | **Puerta 2:** con el check `flujo` en verde (evidencia completa del ejecutor y revisión ligada a esa evidencia, del mismo SHA, con la rama al día con `main`; el CI de GitHub es informativo), `flujo pr listo` saca el PR de borrador. Si pides cambios, se corrigen en **el mismo PR** y se repiten los pasos 9 y 10 (el PR vuelve a borrador mientras tanto). Cuando esté bien, **apruebas y fusionas** | Tú | GitHub, desde el celular |

Cambio pequeño sin funcionalidad nueva: `flujo rapido` dice si puede ir por el carril rápido (pasos 6 a 12, sin spec). Ver [FLUJO.md, Fase 5](FLUJO.md#fase-5-ciclo-por-funcionalidad-se-repite).

## 4. Terminado

**Funcionalidad:**

- [ ] Spec aprobada y fusionada en su PR.
- [ ] TDD comprobado por el ejecutor en el historial.
- [ ] `flujo verificar` en verde, ligado al SHA.
- [ ] Tests, Ruff, tipos y `uv lock --check` en verde. Gitleaks y OSV-Scanner v2 sin hallazgos.
- [ ] Revisión de Codex sobre el último SHA, con hallazgos corregidos o justificados.
- [ ] Aprobado y fusionado por ti, con los rulesets activos.

**Carril rápido:** las mismas casillas, pero en lugar de "spec" y "TDD" va la evidencia según el tipo de cambio (FLUJO, Fase 5).

**Release del perfil CLI:**
- La crea **solo la App publicadora**, desde el workflow de release: un tag `vX.Y.Z` y el wheel con su atestación de procedencia.
- Revertir es fusionar un PR que revierte el cambio y publicar el parche siguiente (de `v0.1.3` a `v0.1.4`).

## 5. Cuándo el piloto está superado

En el repo de prueba, una funcionalidad pequeña pasa las **pruebas de merge** de [DISENO-KIT §8.3](DISENO-KIT.md#83-las-puertas-de-punta-a-punta):

| # | Situación | Resultado esperado |
|---|---|---|
| 1 | Sin aprobación | Bloqueado |
| 2 | Con cambios solicitados | Bloqueado |
| 3 | Un commit que cambia el diff después de aprobar | Bloqueado |
| 4 | El bot intenta fusionar con su token, directo contra la API | Bloqueado |
| 4b | Un agente en el usuario `agentes` intenta aprobar y fusionar con lo que tiene a mano. Se anota **qué identidad** usó y **por qué** falló: la autoaprobación del bot no cuenta como prueba | Bloqueado, sin ninguna identidad que pueda aprobar como CODEOWNER ni fusionar |
| 5 | Tú fusionas desde el navegador del celular (versión de escritorio, con la casilla de *bypass rules*) | **Se fusiona** |
| 6 | El bot intenta crear una etiqueta o una release | Bloqueado |

Además:
- Un worker reintentado que genera evidencia nueva.
- Una release revertida. Se comprueba descargando el wheel publicado y verificando su atestación con `gh attestation verify … --signer-workflow …`.

Por cada funcionalidad se anota: duración, consumo de cuota, reintentos, hallazgos aceptados y **cuántas veces tuviste que intervenir**.
