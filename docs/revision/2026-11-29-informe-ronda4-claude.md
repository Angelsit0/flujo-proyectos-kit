# Informe de revisión, ronda 4: juicio final (Claude Opus 5.5, esfuerzo max, otra cuenta, solo lectura)

> Generado el 2026-11-29 con `claude -p` y escritura bloqueada. Verifica la v4 (`65a687d`, `c100921`, `a934988`).

**Alcance.** Revisé la v4 (`65a687d`, `c100921`) y también un commit de hoy, `a934988`, que fija Docker como ejecutor y anota que el repo del kit se creó privado. No ejecuté pruebas: leí los documentos y la documentación oficial.

## 1. Veredicto

**LISTO CON CAMBIOS MENORES.** No hay bloqueantes. Conviene hacer estos cinco cambios antes del paso 0, porque ese paso se hace a mano y antes de que exista la spec:

1. **Tu sesión: cerrarla, no "no dejarla abierta", y probar lo que se puede probar** (PILOTO §1.3 y §1.6; DISENO §7.4, puntos 1 y 5; PREPARACION §2; FLUJO §3).
   - **Cerrar sesión en todos los navegadores del usuario de los agentes, incluido el de Orca.** Cerrar la pestaña no basta. Los agentes manejan el navegador de Orca con `orca click`/`orca fill`, y "Agent-driven browser commands inherit the active profile" ([Orca, perfiles](https://github.com/stablyai/orca/blob/v1.4.281/docs/site/content/docs/browser/profiles.mdx)).
   - **Lo mismo en otras apps:** VS Code y GitHub Desktop, y ninguna variable `GH_TOKEN` ni `GITHUB_TOKEN` con un token tuyo. Si no puedes asegurarlo, pon Orca y los agentes en un usuario de Windows nuevo.
   - **Borrar "Apruebas y fusionas desde el navegador"** de PREPARACION §2 y de la fila de `gh` en FLUJO §3: dicen lo contrario que PILOTO.
   - **Reescribir el canario del worker.** El worker corre con tu mismo usuario de Windows, así que siempre puede leer tus archivos: la prueba no se puede cumplir tal como está escrita. Lo que hay que probar es que no encuentra ninguna credencial de GitHub tuya y no consigue aprobar, ni con la shell, ni con `gh`, ni con `git`, ni con el navegador de Orca. El "recurso ficticio" se prueba solo desde el ejecutor.

2. **La lista `allow` todavía ejecuta código del repo en Windows** (DISENO §7.1, §2 y §8).
   - **`git commit *` está permitido y la plantilla trae pre-commit**, que "will now run on every commit" y admite hooks `repo: local` con cualquier comando ([pre-commit](https://pre-commit.com/)). Un escritor que añada con buena intención un hook con `uv run pytest` vuelve a correr el proyecto con tu usuario, sin que nadie te pregunte. Hay dos salidas:
     - no instalar el hook de Git en los worktrees de los agentes, porque Gitleaks ya corre en el ejecutor y en CI;
     - o tratar `.pre-commit-config.yaml` como archivo del juez (en `ask`, en la guardia `contexto` y con su línea en CODEOWNERS), solo con hooks remotos fijados.
   - **Negar `docker`, `podman` y `wsl` (con y sin `.exe`)** en Bash y PowerShell, para el escritor y el coordinador. Con tu usuario pueden entrar al ejecutor o reconstruir su imagen, y §4.1 da por hecho que está "fuera del alcance del escritor". El único camino al ejecutor debe ser `flujo probar`/`flujo verificar`, con la imagen fijada por digest fuera del worktree.
   - **Acotar `flujo *` a los subcomandos del escritor.** `flujo actualizar` reescribe `.claude/` y los hooks desde un subproceso, y las reglas `Edit` no llegan ahí.

3. **Releases y pruebas 4 y 6** (DISENO §8.3 y §10; PILOTO §4–5).
   - **Prueba 4:** "el bot" tiene que intentar el merge con su token de instalación, directo contra la API y fuera de Claude. Si lo intenta un agente, lo para la regla `deny` de `gh pr merge`, y el ruleset B queda sin probar. B es lo único que, en GitHub, impide que el bot fusione cuando ya aprobaste. Hoy la fila dice "ruleset B y sin tu credencial": dos motivos en una sola prueba.
   - **El ruleset C debe cubrir todas las etiquetas**, no solo `v*`. Según GitHub, "Users with push access to the repository can create a release" ([REST](https://docs.github.com/en/rest/releases/releases#create-a-release)), y una release inmutable solo congela lo ya publicado ([inmutables](https://docs.github.com/en/code-security/concepts/supply-chain-security/immutable-releases)). Con C solo en `v*`, el bot puede publicar una release con otra etiqueta y su propio wheel. La prueba 6 debe incluir "el bot crea una release".
   - **El bypass de C:** una App publicadora propia, con su clave en un environment `release` limitado a `main`. No sirve la app genérica de Actions: la documentación solo habla de "GitHub Apps" en general, y aunque se pudiera elegir, valdría para cualquier workflow, incluido uno que el bot empuje en una rama.
   - **En la reversión,** además de descargar el wheel: `gh attestation verify <wheel> --repo <dueño>/<repo> --signer-workflow <dueño>/<repo>/.github/workflows/release.yml --source-ref <ref>`. Sin fijar el workflow que firma, la verificación queda a medias: la guía del comando pide validar también la ruta del workflow con `--signer-workflow` ([gh](https://cli.github.com/manual/gh_attestation_verify)).

4. **El orden de siembra del paso 0** (PILOTO §1.2; DISENO §8.3 D12 y §10, paso 0).
   - **Primero CI, después rulesets.** Desde tu cuenta (antes del punto 3, o desde otro dispositivo), sube a `main` de cada repo CODEOWNERS y un CI mínimo con un check de nombre fijo que corra siempre, sin filtros de rutas. Deja que corra una vez y solo entonces crea A, B y C.
     - Para fijar la app de origen, GitHub exige que esa app "must have recently submitted a check run" ([reglas](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets)).
     - Un check obligatorio que se omite queda "Pending" y bloquea, también en el PR de spec ([checks](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks)).
   - **La App necesita además el permiso `workflows`**, porque el primer PR del proyecto (PILOTO §2.5) trae `.github/workflows/` ([permisos de App](https://docs.github.com/en/apps/creating-github-apps/registering-a-github-app/choosing-permissions-for-a-github-app)). Con ese permiso, el bot puede cambiar workflows en sus ramas; por eso la clave del publicador va en el environment del cambio 3.

5. **La guardia `modo` y los modos prohibidos, en la configuración gestionada** (DISENO §7.4; PILOTO §1.1).
   - **"Fuera del repo" no basta.** Un `disableAllHooks` de proyecto o local, o un `--settings` en los argumentos de un agente de Orca, apaga los hooks de usuario ([hooks](https://code.claude.com/docs/en/hooks)). En cambio, nada por debajo anula `C:\Program Files\ClaudeCode\managed-settings.json` ([gestionada](https://code.claude.com/docs/en/managed-settings)).
   - **Qué va en esa configuración:**
     - `permissions.disableBypassPermissionsMode` y `permissions.disableAutoMode` en `"disable"`, que es su uso documentado ([permisos](https://code.claude.com/docs/en/permissions));
     - las `deny` de `gh pr merge`, `gh pr review` y `gh auth`;
     - la guardia `modo`, con una lista de modos **permitidos** (`default`, `acceptEdits`, `plan`). `permission_mode` también puede valer `auto`, y hoy ese modo pasaría.
   - **PILOTO §1.1:** ningún agente con argumentos ni entorno personalizados. Orca saca del ajuste global a todo agente que tenga un valor propio ([Orca](https://github.com/stablyai/orca/blob/v1.4.281/docs/site/content/docs/agents/supported.mdx)).

**Pendiente de tus decisiones antes del paso 0:**
- **D6:** el repo del kit se creó privado en Free. Hasta que sea público o Pro, A, B y C no se hacen cumplir.
- **D12:** sigue marcada como "(pendiente)".

## 2. Tabla de verificación

**Hallazgos de la ronda 3**

| # | Estado | Nota |
|---|---|---|
| 1 · Sesión humana y código del candidato | **Parcial** | El diseño ya separa: apruebas desde el celular u otro usuario, `uv run` y pytest salieron de `allow`, existen `flujo probar` y el ejecutor aislado (Docker desechable desde `a934988`), y hay prueba en el paso 0. Quedan dos fugas: pre-commit por `git commit` y sesiones que siguen abiertas (navegador de Orca, otras apps). Cambios 1 y 2 |
| 2 · Credencial del bot | **Resuelto** | GitHub App en los dos repos y un PR de ensayo en cada uno. Falta el permiso `workflows` (cambio 4) |
| 3 · Pruebas de merge | **Parcial** | Seis pruebas, con camino positivo, bot después de aprobar y ruleset B. La prueba 4 mezcla dos motivos (cambio 3). No hay prueba de un SHA nuevo con el mismo diff |
| 4 · Lo que ve `doctor` | **Parcial** | CODEOWNERS se valida aparte, el bypass lo verificas tú y "sin verificar" nunca sale en verde. El check ligado al SHA queda para después, y eso está dicho. "Un PR de spec tiene su propio conjunto de checks" no encaja con los checks obligatorios: el que se omite queda "Pending" |
| 5 · SessionStart y guardia global | **Resuelto** | `PreToolUse` con `*` que niega en bypass, `SessionStart` solo avisa, ruta de Orca, `peligrosos` falla cerrada. Ajuste nuevo en el cambio 5 |
| 6 · Release | **Parcial** | Ruleset C, releases inmutables, atestación y descarga del wheel. Pero C cubre solo `v*`, el publicador no tiene identidad de bypass y la atestación no se verifica (cambio 3) |
| 7 · Codex fuera de Git | **Resuelto** | `--skip-git-repo-check` existe en 0.172.0 ([cli.rs](https://github.com/openai/codex/blob/rust-v0.172.0/codex-rs/exec/src/cli.rs)), entrada por stdin, aprobaciones `never` y canario con informe y escritura rechazada. ORCA §4 paso 3 conserva el comando viejo |
| 8 · Carril rápido y SemVer | **Resuelto** | Terminado por carril, y `v0.1.3` → `v0.1.4`. El carril rápido pasa por el paso 7, que exige TDD (para la spec) |
| 9 · Restos de texto | **Parcial** | Corregidos README, §1, §11, las métricas, `.flujo/**`, las reglas de PowerShell y `env.example`. Pero `allow` conserva `git commit *`, que no respeta la separación del hallazgo 1 (cambio 2) |

**Filas "Parcial" de la ronda 3**

| Fila | Estado | Nota |
|---|---|---|
| N1 · Credencial humana | **Parcial** | Ver hallazgo 1 y cambio 1 |
| N2 · Ruleset | **Resuelto** | La promesa se ajustó a lo que GitHub hace: anula por diff y el bypass lo verificas tú. Que A y B se suman está documentado |
| N3 · PowerShell y guardias que fallan | **Resuelto** | Sintaxis `PowerShell(...)` documentada, comandos compuestos analizados por partes, `modo` con `*`, `peligrosos` con `onFailure: block` |
| N7 · Guía para no expertos | **Parcial** | §0, §2 y "qué mirar" resuelven casi todo. Faltan el orden de siembra y `workflows` (cambio 4), y un comando del revisor completo para copiar |
| N8 · Contradicciones | **Resuelto** | Las tres citadas están corregidas. Hay otras nuevas (abajo) |
| N9 · Entorno del revisor | **Resuelto** | `--skip-git-repo-check`, stdin y la nota sobre `--bare` |
| R1-1 · Permisos efectivos | **Resuelto** | Ruta de Orca y excepciones por agente verificadas; guardia con `*`. Mejor en la configuración gestionada (cambio 5) |
| R1-2 · Aprobación exigible | **Resuelto** | App, diff y SHA diferenciados, bot probado después de la aprobación. La prueba 4 debe aislar B (cambio 3) |
| R1-3 · Ejecución del candidato | **Parcial** | Quedan pre-commit y `docker` al alcance del escritor (cambio 2) |
| R1-4 · Protocolos de guardias | **Parcial, sin efecto en v0.1** | En el piloto Codex solo revisa. La autorización puntual en Codex sigue sin concretar |
| R1-9 · Cadena de suministro | **Resuelto** | `uv lock --check`, OSV v2 con el `uv.lock` identificado y `specify-cli` cotejado con `herramientas.lock` |
| R1-11 · Independencia de revisión | **No resuelto, sin efecto en v0.1** | "Orca registra la familia" sigue sin un dato persistido; con una sola familia escritora no importa |

**Contradicciones nuevas**

1. PREPARACION §2 y FLUJO §3 dicen "apruebas desde el navegador". PILOTO §1.3 y DISENO §7.4 prohíben tener sesión de GitHub en el usuario de los agentes. → cambio 1.
2. DISENO §7.4 dice que los agentes corren con tu usuario y, en el punto 5, exige que un worker no pueda leer un recurso tuyo. → cambio 1.
3. → cambio 2:
   - PILOTO dice "Nada del proyecto corre en Windows con tu usuario", pero `git commit *` está permitido y la plantilla trae pre-commit.
   - DISENO §4.1 dice que el ejecutor está "fuera del alcance del escritor", y el escritor tiene `docker`.
4. DISENO §7.4 dice que la guardia va en la configuración de usuario "para que un PR no la pueda quitar". La precedencia documentada de `disableAllHooks` lo desmiente. → cambio 5.
5. PILOTO §4 dice que la release "la crea solo el workflow". Eso no se sostiene con C solo en `v*` y un bot con permiso de push. → cambio 3.
6. D12 da solo `contents` y `pull_requests`, pero el primer PR (PILOTO §2.5) trae workflows. → cambio 4.
7. `a934988` fija Docker, pero PILOTO §1.4 y DISENO §7.4 y §11 siguen ofreciendo WSL2 primero. → spec.
8. → spec:
   - El "PR de spec con sus propios checks" de §8.3 no encaja con cómo funcionan los checks obligatorios.
   - El carril rápido pasa por el paso 7, que exige TDD.
   - En la puerta 1, "solo spec, plan y contratos" no es lo que genera Spec Kit v1.4.4 ([plan.md](https://github.com/github/spec-kit/blob/v1.4.4/templates/commands/plan.md)).
9. Erratas → spec:
   - La tabla de DISENO §8 dice "sin bypass", pero B lo tiene.
   - "Un commit nuevo anula" (FLUJO §6, ORCA paso 9): lo que anula es un cambio en el diff.
   - La alternativa a B de §8.3 no funciona: con `contents: write` el bot puede fusionar, y sin él no puede empujar.

**Verificado en la web (lo que pediste)**

- **Rulesets A + B: funciona como dice §8.3.**
  - Las reglas "are aggregated" y "the most restrictive version of the rule applies" ([about rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets)).
  - GitHub pone como ejemplo un bot con bypass en un ruleset que sigue sujeto a otro ruleset con la lista de bypass vacía ([blog de GitHub](https://github.blog/news-insights/product-news/github-repository-rules-are-now-generally-available/)).
  - Con el modo "For pull requests only", el actor "can then choose to bypass any branch protections and merge that pull request" ([crear rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository)).
  - En un repo personal, "solo para ti" se configura con el rol *Repository admin*: los usuarios individuales no aparecen entre los actores posibles.
- **Releases inmutables y etiquetas.**
  - Congelan la etiqueta y los archivos "after publication" y generan solas una atestación.
  - No limitan quién crea releases (ver cambio 3).
  - "Restrict creations" admite patrones de etiqueta.
  - Que la app de Actions pueda ser actor de bypass no está documentado.
- **`PowerShell(...)`: correcto.**
  - "PowerShell permission rules use the same shape as Bash rules", con el ejemplo `PowerShell(git commit *)`.
  - Claude "parses the PowerShell AST and checks each command in a compound command independently" ([permisos](https://code.claude.com/docs/en/permissions)).
  - Las `deny` de `Read`/`Edit` cubren `cat` en Bash; para PowerShell la documentación no dice nada, así que la guardia `secretos` sigue haciendo falta.
- **Otros puntos que coinciden con v4:**
  - En modo bypass, los hooks "still execute and can block" ([SDK](https://code.claude.com/docs/en/agent-sdk/permissions)).
  - `onFailure` existe desde la v2.1.295.
  - Orca tiene los modos Manual/Yolo y respeta los ajustes por agente.
  - Con `automount=false` todavía se pueden montar los discos a mano ([WSL](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)).

## 3. Bloqueantes

**Ninguno.** Lo que queda, o falla de forma visible en las pruebas del paso 0 y de §8.3, o se cierra con los cinco cambios sin tocar el diseño. Los dos bloqueantes de la ronda 3 están resueltos en lo esencial: la aprobación ya no vive donde corren los agentes, y el bot usa una identidad que GitHub admite.

## 4. Para la spec del kit

1. **Evidencia en la puerta 2.** Desde el celular solo ves GitHub, así que `flujo revisar` y `flujo verificar` deben publicar su salida completa en el PR, ligada al SHA, sin que el coordinador la resuma. Y PILOTO §5 debe decir que en v0.1 esa evidencia la publica el bot: el piloto demuestra el flujo, no que la evidencia sea infalsificable.
2. **TDD sin atajos de configuración.**
   - En el commit verde se ejecutan y pasan los mismos tests (por *node id*) que fallaron en rojo, y no baja el número de tests recogidos.
   - `conftest.py`, `[tool.pytest]`, `pytest.ini`, `setup.cfg` y `tox.ini` cuentan como tests.
3. **Un solo check obligatorio** que siempre corre y decide qué aplica (spec, código o carril rápido). `flujo verificar` tiene que aceptar la evidencia del carril rápido.
4. **Ejecutor Docker:**
   - usuario no root, `--cap-drop ALL` y `no-new-privileges`;
   - red solo para instalar desde el lockfile, y `--network none` al correr los tests;
   - imagen del kit fijada por digest;
   - alinear PILOTO §1.4 y DISENO §7.4 y §11 con Docker.
5. **SHA nuevo con el mismo diff** (por ejemplo, un rebase). La aprobación sobrevive porque "GitHub records the state of the diff". `flujo` debe comparar el SHA de la evidencia con el HEAD del PR y, si no coinciden, repetir el ejecutor y la revisión.
6. **Comprobar la puerta 1 antes de despachar.** No hay comando de despacho (el coordinador llama a `worker-start`). Hay que decidir quién verifica que la spec ya está en `origin/main`; por ejemplo, `flujo probar`.
7. **Otras "sesiones tuyas".**
   - El revisor Codex debe arrancar sin MCP de usuario ni `AGENTS.md` global, con un `CODEX_HOME` propio.
   - Los workers de Claude deben arrancar sin los conectores de la cuenta: en esta sesión, por ejemplo, Google Drive está conectado.
8. **Detalles de GitHub y de texto:**
   - en la prueba 5, comprobar que GitHub Mobile fusiona con el bypass de B (si no, usar el navegador de otro dispositivo);
   - la lista de archivos esperados en el PR de spec;
   - un comando del revisor completo para copiar en PILOTO §0;
   - las erratas de la contradicción 9.

## 5. Lo que no debe cambiar

- Dos PR por funcionalidad, con el candado en GitHub; las puertas de Orca solo avisan.
- Aprobar y fusionar desde otro dispositivo, con el bot como autor. A sin bypass y B solo para fusionar: GitHub confirma que así se suman.
- Ejecutor separado y desechable, revisor en carpeta temporal con el material por stdin, y la prueba de TDD sacada del historial, por SHA e intento.
- El alcance corto del piloto: CLI, un escritor, un revisor, seis pruebas con camino positivo, un reintento, una release revertida y la cuenta de tus intervenciones.
- `env.example` con todo `.env*` negado, reglas en las dos shells, `onFailure: block` y "sin verificar" nunca en verde.
