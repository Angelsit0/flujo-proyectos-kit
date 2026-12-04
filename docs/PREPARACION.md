# Antes de implementar: qué falta decidir y preparar

El kit **no se empieza a programar** hasta que esta lista esté completa. Así arrancamos con algo definido, no improvisado.

> Actualizado el 2026-11-28 con la [revisión de Codex](revision/2026-11-28-informe-codex.md) y la [segunda revisión](revision/2026-11-28-informe-ronda2-claude.md): el primer corte se reduce a un **piloto mínimo** (perfil CLI, un escritor y un revisor), descrito en [PILOTO.md](PILOTO.md).

## 1. Decisiones tuyas

Para empezar el piloto bastan **D1, D2, D6, D12 y D13**. Ya quedan fijados por diseño: **el merge lo haces tú en GitHub: apruebas en GitHub Mobile y fusionas en el navegador del celular en versión de escritorio**; `.flujo/estado.json` no se versiona (la evidencia la produce el ejecutor); la release del perfil CLI es un tag con su wheel en GitHub Releases. Las demás pueden quedar en su recomendación y revisarse cuando el piloto termine.

| # | Decisión | Opciones | Recomendación | ¿Para el piloto? |
|---|---|---|---|---|
| D1 | ¿Apruebas el flujo de [FLUJO.md](FLUJO.md) v3, incluida la Fase 1.5? ✅ **Decidido (2026-11-30): sí.** | Sí / cambios | — | ✅ |
| D2 | ¿Orca sigue como centro de mando? ✅ **Decidido (2026-11-30): Orca**, con los permisos de agentes en **Ask**. | Orca / otro | **Orca** ([ORCA.md](ORCA.md)), con sus permisos de agentes fuera de YOLO | ✅ |
| D3 | Herramientas externas del primer corte | Lista de [HERRAMIENTAS.md](HERRAMIENTAS.md) | Piloto: Spec Kit, grill-me, OSV-Scanner, Gitleaks. El resto después | No |
| D4 | Codex: modelos y papeles | Revisor / diseñador / paralelo / rescate | Piloto: **solo revisor** (`gpt-6.2-astra`, high). Los otros papeles después | No |
| D5 | Arquitecturas y stacks por defecto del kit | Los de [ARQUITECTURAS.md](ARQUITECTURAS.md) | Piloto: perfil CLI. Web, API y escritorio después, uno por uno | No |
| D6 | ¿Dónde viven el repo del kit y el de prueba (cuenta personal u organización), y con qué plan? ✅ **Decidido (2026-11-29): públicos, en tu cuenta personal.** El del kit ya es público: https://github.com/Angelsit0/flujo-proyectos-kit | Personal público / personal con GitHub Pro / organización con Team | **Personal: públicos o Pro. Organización privada: Team.** En un repo privado con GitHub Free los rulesets, las revisiones obligatorias y CODEOWNERS **no se hacen cumplir**, y la puerta 2 quedaría sin candado | **Sí** |
| D7 | Herramientas de interfaz por defecto | Las de [HERRAMIENTAS.md § 6](HERRAMIENTAS.md#6-diseño-de-interfaces) | Las marcadas "Adoptar" (no entran en el piloto CLI) | No |
| D8 | ¿Qué pasa con el kit viejo (`Documents\kit-proyectos` v0.2.1)? | Archivar / dejar | Dejarlo hasta que el nuevo esté probado en un proyecto real; luego archivar (te lo confirmo antes) | No |
| D9 | Guardia `tdd`: propia (determinista), tdd-guard (valida con un modelo) o ambas | Propia / tdd-guard / ambas | Propia como base; tdd-guard en **Probar** | No |
| D10 | Adaptador de agentes para Codex | Reutilizar el de wshobson/agents (MIT, fijado) / escribir uno propio | Reutilizarlo, **con el mapa de modelos propio** (el suyo está desactualizado) | No |
| D11 | Entrega del preset y la extensión | Catálogo privado del kit en GitHub / `--dev` desde una copia local | `--dev` en el piloto; catálogo privado cuando el kit esté en GitHub | No |
| D12 | Identidad que abre los PR (para que tú puedas aprobarlos) ✅ **Decidido (2026-11-30): dos GitHub Apps.** | GitHub App / cuenta bot miembro de una organización | **Dos GitHub Apps** instaladas solo en los dos repos: el **bot** (`contents`, `pull_requests`, `workflows`) y la **publicadora** de releases (clave en un environment `release` limitado a `main`). Un token fino de una cuenta bot **colaboradora** de un repo personal no sirve (limitación documentada de GitHub) | ✅ |
| D14 | ¿Dónde corren Orca y los agentes? ✅ **Decidido (2026-11-30): en un usuario de Windows aparte, `agentes`**, estándar, sin sesión de GitHub. Así no se toca tu usuario ni tus otros proyectos. | Tu usuario / usuario aparte | Usuario aparte | ✅ |
| D13 | Dónde corre el **ejecutor** (tests y app, también durante el desarrollo) | Distro de WSL2 dedicada / contenedor (Docker o Podman) | ✅ **Decidido (2026-11-29): Docker.** Un contenedor desechable por ejecución, con la imagen del kit fijada por digest, usuario no root, `--cap-drop ALL`, `no-new-privileges`, sin volúmenes del host ni el socket del motor, sin secretos; red solo para instalar desde el lockfile y `--network none` al correr los tests | ✅ |

## 2. Preparación que haces tú (pide iniciar sesión o cambiar configuración)

- [x] Sesión de Codex iniciada en esta PC (`codex login`, 2026-11-28). En Orca quedó como cuenta "System default".
- [x] Modelos de la cuenta de Codex vistos (`~/.codex/models_cache.json`): `gpt-6.2-astra`, `gpt-6.2-sol`, `gpt-6.1-terra`, `gpt-6-luna`.
- [x] **Quitar el modo YOLO** de los permisos de agentes en la configuración de Orca (2026-11-30): opción por defecto **Ask**, sin excepciones ni argumentos por agente.
- [ ] **Tu credencial de GitHub fuera del alcance de los agentes (D14):** los agentes viven en el usuario de Windows `agentes`, que no tiene ninguna sesión de GitHub y no puede leer tu perfil. En tu usuario no hace falta cerrar nada. Se verifica en el punto 9 de [ESTADO.md](ESTADO.md).
- [x] Crear la GitHub App **del bot** e instalarla solo en los dos repos (D12): **verificada** con su clave (permisos e instalación).
- [ ] La App **publicadora**: está **creada** y su clave está en el entorno `release` de los dos repos, pero **falta verificar** su instalación, sus permisos y una publicación real (§3.2.4).
- [x] Instalar **GitHub Mobile** en el celular. Tu cuenta tiene doble autenticación. En la app **apruebas**; para **fusionar** usas el navegador del celular en versión de escritorio, porque la app no ofrece la excepción del ruleset B.
- [ ] (Después del piloto) Registrar la segunda cuenta de Claude en Orca: `orca account add --agent claude --label <nombre>` (ventana privada del navegador).
- [ ] (Opcional) Activar el inicio de sesión con código de dispositivo en ChatGPT (Configuración → Seguridad) para registrar Codex como cuenta gestionada de Orca.
- [ ] Instalar Obsidian (gratis) si quieres navegar el cerebro como bóveda.

## 3. Lo que preparo yo después de tus respuestas (todavía sin código del kit)

1. **Revisión de seguridad** de cada herramienta externa del piloto: leer cada archivo, fijar el commit y anotarla en `herramientas.lock`.
2. **Spec del propio kit** con Spec Kit: `/speckit-constitution` y `/speckit-specify` (Opus high), con revisión cruzada de Codex.
3. **Puerta 1:** apruebas la spec del kit.
4. Recién ahí, implementación TDD del piloto en el orden de [DISENO-KIT §10](DISENO-KIT.md#10-cómo-se-construirá-el-kit-después-de-la-revisión).

### 3.1 Lo que la spec del kit tiene que precisar (de la ronda 4)

La ronda 4 dio el diseño por **listo con cambios menores** (aplicados). Estos puntos no bloquean, pero la spec del piloto los tiene que fijar:

1. **Evidencia en la puerta 2:** `flujo revisar` y `flujo verificar` publican su salida completa en el PR, ligada al SHA, sin resúmenes del coordinador.
2. **TDD sin atajos:** en el commit verde pasan **los mismos tests** (por *node id*) que fallaron en rojo, y no baja el número de tests recogidos. `conftest.py`, `[tool.pytest]`, `pytest.ini`, `setup.cfg` y `tox.ini` cuentan como tests.
3. **Un solo check que decide** (`flujo`), que siempre corre y decide qué aplica: spec, código o carril rápido. El ruleset A exige dos controles, `flujo` y el estado `flujo-vigente` (lo invalida el workflow de comentarios y solo lo restablece `flujo`; spec del piloto, FR-032), este último recién cuando el juez de la base ya lo publica (T064).
4. **Ejecutor Docker:** usuario no root, `--cap-drop ALL`, `no-new-privileges`, red solo para instalar desde el lockfile y `--network none` en los tests, imagen fijada por digest.
5. **SHA nuevo con el mismo diff** (un rebase): GitHub conserva la aprobación, así que `flujo` compara el SHA de la evidencia con el HEAD del PR y, si no coinciden, repite ejecutor y revisión.
6. **Puerta 1 antes de despachar:** `flujo probar` se niega a correr si el commit de la spec no está en `origin/main`.
7. **Otras sesiones tuyas:** el revisor Codex arranca con un `CODEX_HOME` propio, sin MCP de usuario ni `AGENTS.md` global; los workers de Claude, sin los conectores de la cuenta (Drive, Gmail, etc.).
8. **Detalles:** ~~comprobar que GitHub Mobile fusiona con el bypass del ruleset B~~ comprobado el 2026-11-30: **no** fusiona; se aprueba en la app y se fusiona en el navegador del celular en versión de escritorio. Falta la lista de archivos esperados en el PR de spec (todo dentro de `specs/NNN-…/`).
9. **Que tus PR se vean:** el bot asigna cada PR que abre al dueño del repo. Así aparece en el filtro *Assigned to you* de GitHub y de GitHub Mobile mientras esté abierto. Por defecto, la lista de PR solo muestra los que creaste tú, y los del bot salen de *Review requests* apenas los apruebas.

### 3.2 De la revisión de Codex del paso 0 (2026-11-30)

[Informe completo](revision/2026-11-30-informe-codex-paso0.md). Lo que la spec y el piloto tienen que resolver:

1. **El lanzador comprueba la identidad:** `flujo` se niega a despachar un agente si el SID del proceso no es el del usuario `agentes`. Así ningún agente del kit trabaja en el usuario del dueño.
2. **Ejecutor e identidad de Docker:** `agentes` no está en `docker-users`. Hay que decidir quién usa el motor y cómo se limita a `flujo probar` y `flujo verificar`, y probar que desde el contexto de los agentes no se llega al motor directamente.
3. **Las seis pruebas de merge con evidencia:** por prueba, el SHA, quién hizo el push, la revisión vigente, el check y el motivo exacto de GitHub. Incluye check fallido o ausente, cambios solicitados, diff modificado y reaprobación.
4. **Publicadora:** verificar permisos e instalación, una release real desde el workflow, una etiqueta preexistente sin release y un borrador. Si hay dudas sobre las copias de su clave, rotarla.
5. **El check `flujo` es provisional:** solo imprime un mensaje. No valida nada hasta que exista `flujo verificar`.
6. **Herramientas:** `uv tool install` de Spec Kit fija el commit pero no las dependencias (fijarlas con un lock). grill-me falta en `herramientas.lock`. El SHA256 de Gitleaks es el del ZIP y el de OSV el del ejecutable.
7. **Regla `require_extra_approval_for_unattributed_changes`** del ruleset A: GitHub la agrega sola. Documentar cuándo se activa.
8. **El dueño nunca hace push a una rama de PR:** con un solo CODEOWNER, su propio push invalida su aprobación (`require_last_push_approval`).

## 4. Cómo sabremos que el piloto está listo

- `flujo doctor` en verde en esta PC: canarios de las guardias **con el agente real** (Bash, PowerShell, fallo del intérprete, rechazo en YOLO), ruleset leído por la API y tu credencial de GitHub ausente.
- `flujo nuevo prueba --perfil cli` crea un proyecto que pasa su propio CI (tests, Gitleaks, OSV), con su manifiesto.
- Un ciclo completo de una funcionalidad pequeña en Orca, sobre un repo de prueba en GitHub con ruleset, que pase las **seis pruebas de merge** de [DISENO-KIT §8.3](DISENO-KIT.md#83-las-puertas-de-punta-a-punta) (incluido el camino positivo), más **un worker reintentado y una release revertida**.
- Mediciones por funcionalidad: duración, consumo observable de cuota, reintentos, hallazgos aceptados y cuántas veces tuviste que intervenir.

Después del piloto, cada perfil nuevo (web, API, escritorio) tiene que pasar el mismo ciclo antes de marcarse como listo.
