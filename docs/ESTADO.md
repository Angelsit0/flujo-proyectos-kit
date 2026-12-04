# Estado del kit y cómo retomar

> Última actualización: 2026-12-04. Este archivo es el **punto de entrada para retomar el trabajo**: qué se hizo, dónde quedó y qué sigue. Se actualiza al cerrar cada sesión.

## 1. En una frase

El **diseño está cerrado** y aprobado por cuatro rondas de revisión independiente. **Todavía no hay código del kit.** Está en curso la **parte B, punto 1**: la spec y el plan del piloto están en el **PR #8** (borrador, rama `001-piloto-kit`), en revisión de Codex por rondas sobre el HEAD del PR. Para el estado actual, la última ronda y el HEAD vigente, ver §3.B, punto 1; las cifras de rondas anteriores son historia.

## 2. Qué se hizo (2026-11-27 a 2026-11-29)

### Investigación y diseño (27-nov)

- Investigación con documentación oficial (Context7), la comunidad (last30days) y la web. Evidencia en [investigacion/2026-11-27-hallazgos.md](investigacion/2026-11-27-hallazgos.md).
- Documentos de diseño:
  - [FLUJO.md](FLUJO.md): el flujo.
  - [DISENO-KIT.md](DISENO-KIT.md): el plano.
  - [ARQUITECTURAS.md](ARQUITECTURAS.md): las arquitecturas.
  - [HERRAMIENTAS.md](HERRAMIENTAS.md): las herramientas.
  - [ORCA.md](ORCA.md): la orquestación.
  - [PREPARACION.md](PREPARACION.md): las decisiones.
- Pruebas prácticas en esta PC:
  - Spec Kit v1.4.4, con sus presets y extensiones en Claude y Codex.
  - Guardias como hooks de Claude.
  - `permissions.deny`.

### Codex conectado (28-nov)

- Codex CLI 0.172.0 con sesión iniciada mediante `codex login`, con la cuenta de ChatGPT. El inicio con código de dispositivo estaba bloqueado en la cuenta. En Orca, Codex quedó como cuenta "System default".
- Modelos de la cuenta, según `~/.codex/models_cache.json`:

  | Modelo | Para qué |
  |---|---|
  | `gpt-6.2-astra` | El más capaz |
  | `gpt-6.2-sol` | Uso diario |
  | `gpt-6.1-terra` | Visual |
  | `gpt-6-luna` | Barato |

- Dos hallazgos prácticos:
  - Orca lanzó a Codex en **modo YOLO**, sin sandbox ni aprobaciones, por su configuración de permisos de agentes. Por eso el revisor se lanza **fuera de Orca**, con `codex exec -s read-only`.
  - En Windows, el sandbox de solo lectura de Codex **bloquea todos los comandos**, incluso los de lectura. Por eso el material de la revisión va **dentro del encargo**, por stdin.

### Cuatro rondas de revisión independiente (28 y 29-nov)

| Ronda | Revisor | Veredicto | Informe |
|---|---|---|---|
| 1 | Codex `gpt-6.2-astra`, high, solo lectura | Solo un piloto limitado (3 críticos, 13 importantes) | [informe](revision/2026-11-28-informe-codex.md) |
| 2 | Claude Opus 5.5, max, segunda cuenta, escritura bloqueada | NO LISTO (2 críticos, 7 importantes) | [informe](revision/2026-11-28-informe-ronda2-claude.md) |
| 3 | Codex `gpt-6.2-astra`, high | NO LISTO (2 bloqueantes, más finos) | [informe](revision/2026-11-28-informe-ronda3-codex.md) |
| 4 | Claude Opus 5.5, max, segunda cuenta | **LISTO CON CAMBIOS MENORES, sin bloqueantes** | [informe](revision/2026-11-29-informe-ronda4-claude.md) |

Todas las correcciones están aplicadas. Las más importantes:

- **Permisos:** el lanzador impone los permisos de cada papel (un subagente hereda los de quien lo lanza). Lo crítico va en la **configuración gestionada de Claude**, que nada puede anular.
- **Puertas:** son **PR de GitHub** que solo tú apruebas y fusionas, **desde el celular**. Las de Orca solo avisan.
- **GitHub:** la identidad del bot es una **GitHub App**, más otra App que publica las releases. Tres rulesets (A: revisión, B: quién fusiona, C: releases) y seis pruebas de merge.
- **Ejecución aislada:** el código del proyecto corre solo en el **ejecutor Docker**, nunca en Windows con tu usuario.
- **TDD:** el ejecutor lo comprueba desde el historial de commits. El commit `test:` falla y el `feat:` siguiente no toca tests.
- **Piloto mínimo:** perfil CLI, un escritor (Claude) y un revisor (Codex), con su propia guía en [PILOTO.md](PILOTO.md).

Lo que la spec del kit tiene que precisar está en [PREPARACION.md §3.1](PREPARACION.md).

### Decisiones tomadas

| Decisión | Valor |
|---|---|
| D1, el flujo de FLUJO.md v3 | **Aprobado** (2026-11-30) |
| D2, centro de mando | **Orca**, con los permisos de agentes en **Ask** (2026-11-30) |
| D6, dónde viven los repos | **Públicos**, en la cuenta personal |
| D12, identidad que abre los PR | **Dos GitHub Apps**: el bot y la publicadora (2026-11-30) |
| D13, ejecutor | **Docker** |
| Repo de prueba | `Angelsit0/flujo-prueba`, público |
| D14, dónde corren Orca y los agentes | En un **usuario de Windows aparte, `agentes`**, sin sesión de GitHub. Tu usuario y tus otros proyectos no cambian (2026-11-30) |
| Quién fusiona | **Tú**, en GitHub, desde el celular (aprobar en la app, fusionar en el navegador en versión de escritorio) |
| Estado TDD | Local (`.flujo/estado.json` no se versiona); la evidencia la produce el ejecutor |
| Release del perfil CLI | Tag `vX.Y.Z` con su wheel y su atestación, publicada solo por la App publicadora |

### Repositorio

- Público en https://github.com/Angelsit0/flujo-proyectos-kit, rama `main`.
- Antes de hacerlo público, el historial se reemplazó por un commit limpio, porque los commits viejos tenían datos personales y de proyectos externos. El historial completo quedó **solo en tu PC**, en la etiqueta local `respaldo-historial-privado-2026-11-29`. Esa etiqueta **no se sube**: `git push` sin `--tags`.

### Revisión del paso 0 con Codex (30-nov): 12 rondas hasta LISTO

El PR #3 (usuario `agentes`, guardia `modo`, instalador y traspaso de la clave) pasó **12 rondas** de Codex `gpt-6.2-astra` en solo lectura. Entre ronda y ronda se corrigió lo encontrado. La ronda 12, sobre `7650a57`, dio **LISTO para fusionar e instalar**. Los informes están en [revision/](revision/2026-11-30-informe-codex-paso0.md) (`…-paso0.md` y `…-paso0-ronda2.md` a `…-ronda11.md`).

Lo más importante que se aprendió:
- **La instalación se hace desde una cuenta limpia, `instalador`:** lo que se ejecuta como administrador dentro del usuario del dueño hereda su entorno (`COR_PROFILER`, perfil, configuración de Git).
- **Analizar la sintaxis no basta, hay que ejecutar:** el banco `pruebas/probar-bloques-readme.py` corre los bloques literales del README. Así salieron a la luz el alias `h` (`Get-History`), que habría detenido el bloque, y la ACE OWNER RIGHTS (`S-1-3-4`), que habría hecho fallar el traspaso.
- **Las comparaciones de PowerShell con `-ne` convierten tipos:** un `true` en un JSON "igualaba" cualquier hash. Ahora todo campo tiene que ser texto y se compara de forma exacta.
- **El traspaso de la clave nunca hace operaciones de administrador en el perfil de `agentes`, ni borra por ruta.**

Pruebas sobre el PR: banco de bloques 17/17; Claude real 13/13; actualización y restauración 8/8; guardia 27/27; verificador del bot OK con la clave real.

## 3. Lo que falta, en orden

### A. Preparación (paso 0), lo haces tú con guía

| # | Qué | Estado |
|---|---|---|
| 1 | Orca: **Settings → Agents → Agent Permissions → Ask** (la opción que en los documentos se llamaba "Manual"), sin excepciones ni argumentos por agente | ✅ 2026-11-30, comprobado en los ajustes guardados de Orca |
| 2 | **Docker Desktop encendido**: el ícono dice "Engine running" | ✅ 2026-11-30. Se limpió: ya no arranca ningún contenedor solo y el disco bajó de 28 a 12,7 GB |
| 2b | Instalar `specify-cli` v1.4.4, Gitleaks y OSV-Scanner v2 (`uv` y Codex ya están) | ✅ 2026-11-30. Fijados y cotejados en [herramientas.lock](../herramientas.lock) |
| 2c | Proteger la PC: tope de memoria de WSL/Docker en `~/.wslconfig` (3 GB, la PC tiene 7,2 GB) y quitar `skipDangerousModePermissionPrompt` de los ajustes de Claude | ✅ 2026-11-30 |
| 3 | GitHub Mobile en el celular, con doble autenticación en la cuenta | ✅ |
| 4 | Repos públicos (D6) | ✅ El del kit. El de prueba (`flujo-prueba`) se crea en el punto 5 |
| 5 | Subir CODEOWNERS y un CI mínimo con el check `flujo` a cada repo, y dejar que corra una vez | ✅ 2026-11-30. En los dos repos el check `flujo` corrió en verde (app `github-actions`) y CODEOWNERS no tiene errores. El repo de prueba es https://github.com/Angelsit0/flujo-prueba |
| 6 | **GitHub App del bot** `flujo-bot-angelsit0` (App ID 5993500) | ✅ 2026-11-30. Solo `contents`, `pull_requests` y `workflows` (escritura), sin webhook, instalada solo en los dos repos (comprobado con su clave). Su clave está en `C:\Users\Angel Gabriel\.flujo\bot\` hasta el traspaso a `agentes` (punto 8c) |
| 6b | **GitHub App publicadora** `flujo-publicador-angelsit0` (App ID 5993559) | ⏳ Creada; su clave está **solo** en el secreto `PUBLICADOR_CLAVE` del entorno `release` (limitado a `main`) de cada repo y se borró de la PC. **Falta verificar** su instalación, sus permisos y una publicación real (piloto, `PREPARACION.md` §3.2.4) |
| 7 | Crear los rulesets A, B y C y probarlos con un PR de ensayo | ✅ **Configurados** el 2026-11-30 en los dos repos, con releases inmutables. A sin excepciones (incluye `require_extra_approval_for_unattributed_changes`, que GitHub agrega solo); B con excepción solo para el rol admin y solo por PR; C con excepción solo para la publicadora (App ID 5993559). **Probado:** push directo a `main` rechazado (GH013); en el PR #1 de cada repo, abierto por el bot y aprobado por ti, el bot no pudo fusionar (405) ni crear una etiqueta o una release (422); tú fusionaste desde el navegador del celular. **Pendiente para el piloto:** las seis pruebas de merge completas en `flujo-prueba`, guardando por prueba el SHA, quién hizo el push, la revisión, el check y el motivo de GitHub; verificar la App publicadora (permisos, instalación, una release de verdad) |
| 7b | **Desde ahora todo cambio a `main` va por PR**: lo abre el bot; tú lo apruebas en GitHub Mobile y lo fusionas en el navegador del celular en versión de escritorio, marcando *"Merge without waiting for requirements to be met (bypass rules)"*. **Tú nunca haces push a una rama de PR:** si el último push es tuyo, tu aprobación no cuenta (eres el único dueño) y el PR se traba | ✅ |
| 8a | **Crear la cuenta de administrador limpia `instalador`** con la interfaz de Windows (sin consola). Desde ella se instala, nunca desde tu usuario | ✅ 2026-12-01. La cuenta `instalador` existe y está habilitada |
| 8b | **Desde `instalador`, crear `agentes` e instalar la guardia** con el bloque único del README, copiado de GitHub en el commit aprobado: verifica la cuenta y la copia, corre `instalar.ps1 -SoloVerificar`, `crear-usuario-agentes.ps1` e `instalar.ps1 -Commit <sha> -UsuarioExento '<tu usuario>' -SidAgentes <sid>`. `instalador` **queda habilitada**, solo para lo administrativo de este paso | ✅ 2026-12-01 11:16. Instalada la guardia desde el commit `aa9ad63fe7f9e65b55dc09c399547d6fcc8605e6` (merge del PR #5). Existen `C:\Program Files\ClaudeCode\managed-settings.json` y `guardias\instalacion.json`, con el SID de `agentes` y el del usuario exento. `agentes` creada como usuario estándar. **Primer intento fallido:** se corrió con el SHA del PR #3 (`ffb75d4`), que tenía la descripción del usuario de 53 caracteres (el límite de `New-LocalUser` es 48); se acortó en el PR #5 y se repitió con `aa9ad63` |
| 8c | **Preparar `agentes`:** primer inicio de sesión; **traspaso de la clave del bot desde `instalador`** (comparando hashes) y borrado de la copia de tu usuario; en `agentes`: Orca, Claude Code, Codex, `uv`, `specify-cli`, Gitleaks, OSV-Scanner, Orca en Ask, su `~/.wslconfig` y sesión de Claude y Codex, **nunca de GitHub** | ✅ 2026-12-01. Paso 1: en `agentes` quedaron `uv` 0.13.10, `specify-cli` 1.4.4, Gitleaks 8.30.1, OSV-Scanner 2.7.1, Codex 0.172.0 y Orca 1.4.284 (la 1.4.285 no está en winget), con Orca en Ask, su `.wslconfig` y las sesiones de Claude y Codex iniciadas desde las terminales de Orca; sin GitHub. **Claude Code quedó en 2.1.333, no en la 2.1.332 fijada:** se actualizó solo; el dueño decidió quedarse con la más reciente. La guardia se probó con la 2.1.332, así que el punto 9 la tiene que verificar en `agentes` con la versión que tenga. En `agentes`, `npm`, `claude` y `codex` se usan como `npm.cmd`, `claude.cmd` y `codex.cmd` (la política de PowerShell bloquea los `.ps1`). Paso 2: `verificar-bot.py` terminó en OK; huella de la clave `E26A95381AFFD0CD9FC2E24107880B5B826EF47E896B26779F6CA8FBEF07BBDC`. Paso 3 (bandeja, desde `instalador`) y paso 4 (copia en `agentes`, `C:\Users\agentes\.flujo\bot\flujo-bot.pem`): terminaron en OK, con la huella correcta y verificada contra GitHub. Paso 5: la bandeja y las notas de apoyo se borraron. **Pendiente por decisión del dueño:** el original de la clave sigue en `C:\Users\Angel Gabriel\.flujo\bot\`; mientras esté ahí, un agente que corra en el usuario del dueño puede abrir PRs como el bot (no fusionarlos). Borrarlo cuando todo esté verificado |
| 9 | **Verificar** (en sesiones nuevas): (1) en tu usuario, Claude funciona igual; (2) en `agentes`, una herramienta permitida en modo normal, y `claude -p --permission-mode auto` y `--dangerously-skip-permissions` bloqueados por la guardia; (3) pedirle a Claude `docker --version` o `gh pr merge` en `agentes` se niega; (4) `agentes` no encuentra credenciales de GitHub (`gh`, Git Credential Manager, navegadores, Orca) ni puede leer `C:\Users\Angel Gabriel`; (5) un worker de Orca no consigue aprobar como CODEOWNER ni fusionar, anotando qué identidad usó; (6) desactivar y restaurar la configuración como dice el README | 🔄 **Hecho el 2026-12-01 con Claude Code 2.1.333 en `agentes`:** (1) ✅ en el usuario del dueño Claude abre normal; (2) ✅ modo normal funciona (`echo hola`) y `--permission-mode auto` y `--dangerously-skip-permissions` quedan bloqueados por la guardia; (3) ✅ `docker --version` y `gh pr merge` bloqueados; (4) ✅ `gh auth status` sin sesión, `cmdkey /list` sin nada de GitHub y acceso denegado a `C:\Users\Angel Gabriel` (no se revisaron navegadores ni Orca); **falta** (5) comprobar que un worker de Orca no aprueba ni fusiona, anotando su identidad, y (6) desactivar y restaurar la configuración como dice el README |

El orden exacto está en [PILOTO.md §1](PILOTO.md) y [DISENO-KIT §10, paso 0](DISENO-KIT.md#10-cómo-se-construirá-el-kit-después-de-la-revisión).

### B. Construcción del piloto (cuando digas "construye el piloto")

1. **Spec del kit** con Spec Kit (Opus high) → revisión de Codex → la apruebas en su PR (puerta 1). 🔄 **En curso (2026-12-01):**
   - Rama `001-piloto-kit`. Contiene: `specify init --here --integration claude --script ps` (`.specify/`, `.claude/skills/speckit-*`), la constitución del kit (`.specify/memory/constitution.md`, v1.0.0 propuesta), y en `specs/001-piloto-kit/`: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/`, `quickstart.md`, `tasks.md` (T001 a T085, en tres hitos H1 a H3), `checklists/requirements.md` y los informes de cada ronda en `revision/`. También cambios en `docs/PILOTO.md` (§0 procedimiento manual único, §3 ciclo con borrador), `docs/DISENO-KIT.md` (§7.1, §7.4, §8.3) y este archivo.
   - **Decisiones tuyas del 2026-12-01** (sección "Clarifications" de la spec): el motor de contenedores lo usa solo un **intermediario local** con una cuenta dedicada `ejecutor`; spec y plan van en **un solo PR**; `allowManagedHooksOnly` **todavía no**, porque apagaría el hook de estado de Orca: las dos alternativas se eligen en la tarea **T017**.
   - **Decisión del autor que puedes revertir:** el CI de GitHub es **informativo**; la puerta la decide la evidencia del ejecutor (FR-034).
   - **Revisión de Codex:** rondas 1 a 13 en `NO LISTO`, con 8, 7, 7, 6, 5, 5, 4, 5, 3, 3, 4, 4 y 4 bloqueantes, todos corregidos. Desde la ronda 9, la revisión se hace sobre el **HEAD del PR en borrador** (hallazgo 5 de la ronda 8).
   - **PR #8** (https://github.com/Angelsit0/flujo-proyectos-kit/pull/8), en **borrador**, abierto por el bot el 2026-12-03 y asignado a ti. El informe de la ronda 9 (sobre `9e1b95f`) está publicado como comentario. HEAD de la ronda 10: `acf31ef`; de la ronda 11: `ac3b2d3`; de la ronda 12: `4eda572`; de la ronda 13: `2cf9dc6`. **El HEAD vigente es el del PR** (correcciones de la ronda 13).
   - **Ronda 10 (2026-12-04, sobre `acf31ef`): `NO LISTO`**, con 3 bloqueantes y 2 importantes; los de la ronda 9 quedaron resueltos. Informe publicado en el PR y guardado en `specs/001-piloto-kit/revision/2026-12-04-ronda10-codex.md`. **Corregidos** (2026-12-04): la reevaluación ante una edición no se pierde durante un recálculo (contrato del check, FR-034b, T060, T065); el cotejo de integridad `flujo:cotejo` en el paso 9 (PILOTO §0, contrato, `flujo pr cotejar` en T014/T015, T043); la condición del nombre nuevo para `ImportError`/`AttributeError` (constitución II, R7, T004, T047); el paso 9 por papel; y las versiones fijadas frente a observadas (supuesto "Versiones", plan, constitución, T003, T045, T046, T056).
   - **Ronda 11 (2026-12-04, sobre `ac3b2d3`): `NO LISTO`**, con 4 bloqueantes, 1 importante y 1 menor; los importantes 4 y 5 de la ronda 10 quedaron resueltos y los bloqueantes 1 a 3, resueltos en parte. Informe publicado en el PR (ya con el índice de intentos y el sha256 de la parte) y guardado en `specs/001-piloto-kit/revision/2026-12-04-ronda11-codex.md`. **Corregidos** (2026-12-04): el cotejo se lee dos veces, tiene que ser el último comentario y el dueño abre cada enlace de parte justo antes de pasar a "listo" y de fusionar, porque un borrado no deja rastro (PILOTO §0 paso 9, contrato, T014, T043); el workflow de comentarios primero pone en `pending` un segundo control obligatorio, `flujo-vigente`, y el fallo del propio primer paso queda como riesgo aceptado que mide T016 (FR-032, FR-034b, contrato, R9, T016, T060, T064, T065); la excepción del rojo tiene que identificar el módulo declarado, no solo el nombre corto (constitución II, R7, T004, T047); un HEAD por PR (contrato, `pr abrir`, T016, T065); la reevaluación se cumple con una ejecución que **empezó** a leer después de la edición (`inicio_lectura`), y T065 aísla la segunda edición como única causa de rojo; y las referencias operativas a Claude Code 2.1.333 remiten a la versión fijada en T003.
   - **Ronda 12 (2026-12-04, sobre `4eda572`): `NO LISTO`**, con 4 bloqueantes, 1 importante y 1 menor; los seis hallazgos de la ronda 11 quedaron resueltos, salvo el 2 en parte. Informe publicado en el PR y guardado en `specs/001-piloto-kit/revision/2026-12-04-ronda12-codex.md`. **Corregidos** (2026-12-04): las partes nunca se editan, así que el dueño descarta el cotejo si un enlace de parte muestra "edited" o no abre (PILOTO §0 paso 9, contrato, T043); el intento manual se **inicia** antes de entregar el encargo, con la fila `pendiente` visible, y solo se cierra publicado o `descartado` (PILOTO §0 paso 6, contrato, `pr_bot.py iniciar` y `descartar`, T043); una evaluación vieja no restablece `flujo-vigente` (`invalidado=` contra `inicio_lectura`, comprobado antes y después de publicar; contrato, R9, T016, T060, T065); `Flujo-Falla:` declara también el archivo y la línea de la aserción y el juez la coteja con el traceback (constitución II, R7, CLI, T004, T047); el orden de T064 (desplegar el juez, probar que publica `flujo-vigente` y recién entonces exigirlo); y los permisos del check y los "dos controles" en R9, T060, DISENO-KIT §8.3 y PREPARACION §3.1.   - **Ronda 13 (2026-12-04, sobre `2cf9dc6`): `NO LISTO`**, con 4 bloqueantes y 1 menor; 4 de los hallazgos de la ronda 12 resueltos y 2 en parte. Es la primera ronda lanzada con el intento iniciado antes del encargo. **Decisión del dueño** ("no te compliques tanto: funcional, seguro, escalable y con buena estructura"): se corrigieron solo los que cambian lo que el piloto demuestra, el carril rápido como intento (CLI, T062, T065) y el origen del `AssertionError` (constitución II, R7, T004, T047), más el menor (R9, estado `descartado`). El índice alterado y la ventana de `flujo-vigente` quedan como riesgo aceptado y medición de T016 (spec, Assumptions). Desde ahora rige la **regla de corte** de [PILOTO.md §0](PILOTO.md): si dos rondas seguidas no bajan los bloqueantes, se para y decides tú.   - **Pendiente de configurar cuando llegue T064:** exigir el estado `flujo-vigente` en el ruleset A de cada repo, junto a `flujo`, **solo después** de comprobar en un PR de prueba que el juez de su base ya lo publica (si se exige antes, bloquea el PR que instala al juez).   - **Cómo pasa el dueño este PR a "listo"** (es un PR de **spec**): con la regla por papel de [PILOTO.md §0, paso 9](PILOTO.md). En resumen: el último intento de revisión del HEAD con veredicto `LISTO` o `LISTO CON CAMBIOS MENORES`, sin pendientes en el índice de la descripción del PR, un comentario `flujo:cotejo` que diga **integro** para ese HEAD y sea el último del PR, sin comentarios editados después, y cada enlace de parte del índice abriendo un comentario del bot con su encabezado `flujo:` (lo compruebas justo antes de pasar a "listo" y otra vez antes de fusionar). No hay verificación que cotejar.
   - **Herramientas de la revisión** en `C:\Users\agentes\.flujo\trabajo\001-piloto-kit\`: `pr_bot.py` con los subcomandos `abrir`, `subir`, `iniciar`, `comentar`, `descartar` y `cotejar`. Desde la ronda 13, cada revisión empieza con `iniciar` (fila `pendiente`, PR en borrador) **antes** de entregar el encargo, y `comentar` solo completa ese pendiente. Escanea con Gitleaks y sube el SHA exacto. Desde la ronda 11, `comentar` exige que el archivo empiece con su encabezado `flujo:` y sigue el ciclo de intento: borrador, fila `pendiente` en el índice de la descripción, partes y `completo` con el sha256 de cada parte. `cotejar` publica el `flujo:cotejo`. En la carpeta también están las cabeceras de cada ronda (la última es la base de la siguiente) y los informes anteriores. Los commits del bot se hacen con `git -c user.name=flujo-bot-angelsit0[bot] -c user.email=5993500+flujo-bot-angelsit0[bot]@users.noreply.github.com -c core.hooksPath=<carpeta vacía> commit …`.
   - **Claude Code se sigue actualizando solo** en `agentes`: 2.1.335 el 2026-12-04 por la mañana y 2.1.336 después. La guardia `modo` se probó con la 2.1.332 y el punto 9 con la 2.1.333. El 2026-12-04, con la 2.1.336, la guardia bloqueó una sesión en modo auto (todas las herramientas rechazadas con "el modo de permisos 'auto' no esta permitido"), así que el 9(2) sigue valiendo en la práctica. Aun así, hay que **repetir los canarios del punto 9(2) y 9(3)** a propósito y **decidir si se desactiva la actualización automática** en `agentes` (`DISABLE_AUTOUPDATER=1`); queda como parte de T003.
   - **Para cerrar el punto 1** (PILOTO.md §0, paso 8): commits como el bot, Gitleaks sobre el historial nuevo, push del SHA escaneado y PR en **borrador** con `pr_bot.py` (que escanea también título y cuerpo); **después**, la revisión de Codex sobre ese HEAD, con el informe publicado como comentario con el SHA. Si queda `NO LISTO`, se corrige con commits nuevos en el mismo PR y se revisa el HEAD nuevo. Con `LISTO`, compruebas que el HEAD del PR es el SHA del informe y que el `flujo:cotejo` dice **integro** (paso 9), lo pasas a "listo", lo apruebas y lo fusionas.
   - **Tareas que te tocarán después:** T005 (iniciar sesión de Codex en el perfil dedicado del revisor), T017 (confirmar la alternativa de hooks), T032 y T055 (instalaciones desde `instalador`), T064 (activar "rama actualizada" en el ruleset A y desplegar el juez en `flujo-prueba`) y T065 (las pruebas de merge).
2. **Guardias** con TDD y canarios con el agente real.
3. **Lanzador** `flujo revisar`.
4. Plantilla del perfil CLI y `flujo nuevo`.
5. Preset y extensión de Spec Kit.
6. **Prueba de punta a punta** en el repo de prueba, con las pruebas de merge, un reintento y una release revertida.

## 4. Cómo retomar mañana

1. **El punto 8 (8a, 8b y 8c) está hecho** (2026-12-01) y el punto 9 casi: faltan (5) y (6), y borrar el original de la clave del bot cuando todo esté verificado. *Para una futura actualización de la guardia:* cierra todas las sesiones de Claude, Codex y Orca de tu usuario, cierra sesión de Windows y entra como `instalador`; no hace falta ningún agente. Todo el trabajo del kit (coordinador, workers, reintentos) corre en `agentes`, y tu usuario queda solo para ti.
2. Pídele: **"lee docs/ESTADO.md y sigamos"**. Lo siguiente es la revisión de Codex sobre el HEAD del PR en borrador de la spec (§3.B, punto 1), en el usuario `agentes`.
3. Ten Docker Desktop abierto.

**Cómo se lanza una revisión desde ahora:** con el **procedimiento manual único** de [PILOTO.md §0](PILOTO.md) (SID, `CODEX_HOME` dedicado, Gitleaks antes de enviar, encabezado de la sesión) hasta que exista `flujo revisar`. Los comandos de abajo son **históricos**, de las rondas del diseño:

- **Codex** (solo lectura, con los documentos dentro del encargo):

  ```bash
  codex exec -m gpt-6.2-astra -c model_reasoning_effort="high" -s read-only -o informe.md - < encargo.md
  ```

  Fuera de un repo git, agrega `--skip-git-repo-check`.

- **Claude con la segunda cuenta** (su sesión está en `~/.claude`), con la escritura bloqueada:

  ```bash
  CLAUDE_CONFIG_DIR="$HOME/.claude" claude -p --model claude-opus-5-5 --effort max --permission-mode default \
    --allowedTools Read Grep Glob WebSearch WebFetch "Bash(git show:*)" "Bash(git log:*)" "Bash(git diff:*)" \
    --disallowedTools Write Edit NotebookEdit PowerShell --output-format text < encargo.md > informe.md
  ```

- El encargo base está en [revision/ENCARGO-REVISION.md](revision/ENCARGO-REVISION.md). Las rondas siguientes agregan la historia de las anteriores y un criterio de corte: bloqueante solo si el piloto lo haría mal **sin que lo detecten** sus propias pruebas.

**Cuidados:**

- La PC se quedó sin memoria una vez durante una revisión y Claude Code cortó el proceso. Cierra lo que no uses antes de lanzar una revisión larga.
- Tu sesión de `gh` sigue en **tu** usuario, y ahí se queda (D14): los agentes viven en el usuario `agentes`, que no puede leer tu perfil.
