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

- **Construir el kit** (una vez): todavía no existen `flujo doctor` ni `flujo revisar`. La preparación del punto 1 se hace a mano, y el revisor se lanza a mano. Desde una carpeta temporal vacía, con el encargo (diff, archivos completos que toca, spec y `AGENTS.md` de la rama base) en `encargo.md`:

  ```powershell
  Get-Content encargo.md -Raw | codex exec --skip-git-repo-check -m gpt-6.2-astra -c model_reasoning_effort="high" -s read-only -o informe.md -
  ```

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
| 3 | `flujo revisar --papel spec`: Codex revisa la spec y el plan | Codex, solo lectura | Carpeta temporal |
| 4 | **Puerta 1:** el bot abre el PR de la spec. Mira el informe del revisor (publicado completo en el PR) y que el PR **solo** toque archivos dentro de `specs/NNN-…/`. **Apruebas y fusionas** desde el celular | Tú | GitHub |
| 5 | **Rojo:** un despacho de Orca escribe el test y lo prueba con `flujo probar` → commit `test:` | Claude | Worktree hijo + ejecutor |
| 6 | **Verde:** otro despacho, en el mismo worktree, escribe el código sin tocar tests → commit `feat:` | Claude | Mismo worktree + ejecutor |
| 7 | `flujo verificar`: el ejecutor comprueba el TDD en el historial (o la evidencia del carril rápido), corre tests, lint, `uv lock --check`, Gitleaks, OSV y la prueba de humo | Ejecutor | Docker |
| 8 | `flujo revisar --papel codigo`: Codex revisa el diff y los resultados del ejecutor | Codex, solo lectura | Carpeta temporal |
| 9 | Se corrigen los hallazgos (vuelve al paso 5 o 6) | Claude | Worktree hijo |
| 10 | **Puerta 2:** el bot abre el PR, con el SHA, el informe del revisor y la evidencia publicados en él. Si pides cambios, se corrigen en **el mismo PR** y se repiten los pasos 7 y 8. Cuando esté bien, **apruebas y fusionas** | Tú | GitHub, desde el celular |

Cambio pequeño sin funcionalidad nueva: `flujo rapido` dice si puede ir por el carril rápido (pasos 5 a 10, sin spec). Ver [FLUJO.md, Fase 5](FLUJO.md#fase-5-ciclo-por-funcionalidad-se-repite).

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
