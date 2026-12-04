# Implementation Plan: Piloto del kit flujo (v0.1)

**Branch**: `001-piloto-kit` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-piloto-kit/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

Construir el piloto de `docs/PILOTO.md`: una CLI `flujo` en Python con uv; guardias de hooks en
Python de la biblioteca estándar, instaladas de forma protegida; un intermediario que es el único que
usa el motor de contenedores (con la cuenta `ejecutor`), con una fase de descarga sin el candidato y
una de ejecución sin red; un lanzador que confirma los permisos del revisor Codex antes de mandarle
nada; la publicación de evidencia e informes en el PR con la identidad del bot, filtrada por un
detector de secretos; un check `flujo` que corre desde la rama base y bloquea solo; la plantilla del
perfil CLI con su release, y el preset y la extensión de Spec Kit. Todo se valida con canarios
contra el agente, GitHub y el motor reales (research R1 a R14).

## Technical Context

**Language/Version**: Python ≥ 3.12 (kit y guardias); la imagen del ejecutor fija su propia versión
por digest. PowerShell 5.1 solo para los scripts de instalación que corre `instalador`.

**Primary Dependencies**: biblioteca estándar en guardias e intermediario (con `ctypes` para la API
de Windows); `pyjwt[crypto]` en la CLI (firma de la GitHub App). Herramientas externas: **ya
fijadas** en `herramientas.lock`, Spec Kit 1.4.4, Gitleaks 8.30.1 y OSV-Scanner 2.7.1; **observadas
y por fijar en T003**, Codex CLI 0.172.0, Claude Code (2.1.336 en `agentes` el 2026-12-04, se
actualiza solo) y `uv` 0.13.10; la imagen del ejecutor, por el digest de su base en T046; acciones de
GitHub fijadas por SHA.

**Storage**: archivos. Instalación protegida en `C:\Program Files\flujo\`;
`.flujo/manifiesto.json` (versionado), `.flujo/estado.json` y
`.flujo/guardias.log` (locales), evidencias en `C:\ProgramData\flujo-ejecutor\evidencia\`,
registros del piloto en `docs/piloto/`.

**Testing**: pytest (unidad, tablas de decisión de guardias, *golden files* de la plantilla), más
canarios con el agente real (`flujo doctor --canarios`) y pruebas e2e contra `flujo-prueba`. Ruff,
mypy estricto, `uv lock --check`, Gitleaks y OSV-Scanner v2.

**Target Platform**: Windows 11 (usuarios `agentes`, `ejecutor` e `instalador`); contenedores Linux
en el motor local; GitHub (rulesets, Actions, Apps).

**Project Type**: CLI + hooks + plantillas (herramienta para desarrolladores).

**Performance Goals**: una guardia decide en menos de 1 s por llamada (incluido el arranque del
intérprete); `flujo probar` sobre el proyecto de ejemplo en menos de 2 min con la caché de la imagen;
proyecto nuevo con doctor y CI en verde en menos de 15 min (SC-006).

**Constraints**: nada del proyecto corre en Windows; ningún secreto en argumentos, logs, evidencias
ni encargos; encargos por stdin (tope de 32.767 caracteres en la línea de comandos); la PC tiene
7,2 GB de RAM y el motor está limitado a 3 GB en `.wslconfig`; un solo revisor y un solo escritor.

**Scale/Scope**: una persona, dos repos, un perfil (CLI), cuatro guardias, unas diez órdenes de la
CLI.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio | Cómo lo cumple el plan | Estado |
|---|---|---|
| I. Un control solo existe si se probó | Cada guardia, el revisor, el intermediario y las puertas tienen su canario con el sistema real; `no corrió` es un resultado propio (contrato `cli.md`, código 3) | ✅ |
| II. TDD no negociable | Tareas en pares `test:` → `feat:`; `flujo verificar` recorre todos los commits y comprueba falla declarada y mismos tests (R7); el kit corre sus tests en `arranque.yml` hasta tener ejecutor (R13) | ✅ |
| III. Mínimo privilegio y papeles separados | Lanzador que confirma capacidades antes de mandar el material (R4); intermediario con cuenta propia, canal autenticado en los dos extremos y dos fases (R6); guardias desde la instalación protegida (R2); revisor desde carpeta vacía; publicadora en un trabajo aparte (R10) | ✅ |
| IV. Puertas en GitHub, solo el dueño fusiona | PR por el bot asignados al dueño (R8); check `flujo` desde la rama base con `pull_request_target` sin ejecutar el PR (R9); pruebas de merge registradas (R11) | ✅ |
| V. Fallar cerrado y en capas | Guardias `deny` ante error y `onFailure: block` (R2); `permissions.deny` + guardia + CI; intermediario rechaza pedidos enteros | ✅ |
| VI. Evidencia completa ligada al SHA | Comentarios completos con encabezado por SHA; el check exige el HEAD exacto; reintentos con `intento + 1` | ✅ |
| VII. Simplicidad y alcance | Solo lo de PILOTO.md; guardias e intermediario en la biblioteca estándar; una sola dependencia de la CLI | ✅ (ver Complexity Tracking) |

Re-evaluación tras la Fase 1 (data-model y contratos): sin violaciones nuevas.

## Project Structure

### Documentation (this feature)

```text
specs/001-piloto-kit/
├── plan.md              # Este archivo
├── research.md          # Fase 0
├── data-model.md        # Fase 1
├── quickstart.md        # Fase 1
├── contracts/           # Fase 1: cli.md, guardias.md, intermediario.md, pr-y-check.md
├── checklists/
│   └── requirements.md  # Calidad de la spec
└── tasks.md             # Fase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
flujo-proyectos-kit/
├── pyproject.toml · uv.lock          # Paquete `flujo` (module-root = "cli")
├── AGENTS.md · CLAUDE.md             # Reglas para quien trabaje en el kit
├── cli/flujo/
│   ├── __main__.py · cli.py          # Entrada y subcomandos
│   ├── identidad.py                  # SID del proceso (ctypes)
│   ├── secretos_salida.py            # Detector antes de enviar o publicar
│   ├── github_app.py                 # JWT, token de instalación, PR, comentarios, índice
│   ├── check.py                      # Lógica del check `flujo` (corre desde la base)
│   ├── lanzador.py                   # Papeles, encargo, revisor Codex, informe
│   ├── ejecutor_cliente.py           # Bundle y pedido al intermediario
│   ├── tdd.py                        # estado.json local
│   ├── rapido.py                     # Carril rápido
│   ├── nuevo.py · manifiesto.py      # flujo nuevo y su manifiesto
│   ├── doctor.py · canarios.py       # Comprobaciones y canarios
│   └── pruebas_merge.py · medir.py
├── guardias/
│   ├── hook.py                       # Punto de entrada único (falla cerrado)
│   ├── evento.py · decision.py
│   ├── adaptadores/claude.py · codex.py
│   ├── shell.py                      # Reconocedor de Bash y PowerShell
│   └── secretos.py · contexto.py · peligrosos.py · tdd.py
├── ejecutor/
│   ├── Dockerfile                    # Imagen fijada por digest
│   ├── dentro/                       # Scripts que corren DENTRO del contenedor (TDD, pasos)
│   └── intermediario/                # Servicio de `ejecutor`: tubería, validación, motor
├── instalacion/
│   ├── guardias/                     # `instalador`: intérprete y guardias en C:\Program Files\flujo\
│   └── ejecutor/                     # `instalador`: cuenta `ejecutor`, tarea S4U, imagen
├── bundle/
│   ├── preset/                       # Constitución de proyectos + secciones de plantillas
│   └── extension/                    # extension.yml + commands/*.md
├── plantilla/
│   ├── base/                         # AGENTS.md, CLAUDE.md, .claude/ (con agents/), .codex/, .github/, …
│   └── perfiles/cli/                 # pyproject, src/, tests/, ci.yml, release.yml
├── .github/workflows/
│   ├── flujo.yml                     # Check `flujo` (pull_request_target)
│   └── arranque.yml                  # Ejecutor provisional hasta T057 (research R13)
├── docs/piloto/                      # Registros: pruebas de merge, mediciones
└── tests/
    ├── unit/                         # Guardias (tablas), lanzador, cliente, check, rápido, manifiesto
    ├── golden/                       # Plantilla generada
    ├── canarios/                     # Casos de los canarios (los corre `flujo doctor --canarios`)
    └── e2e/                          # Batería TDD, intermediario, flujo-prueba
```

**Structure Decision**: un solo paquete Python con su CLI en `cli/flujo/`, como fija DISENO-KIT
§1.1. Las guardias y el intermediario quedan fuera del paquete porque se instalan aparte, de forma
protegida (en `C:\Program Files\flujo\` y en la cuenta `ejecutor`), y usan solo la biblioteca
estándar. `paso0/` queda como está (lo instalado en el paso 0).

## Orden de construcción

Sigue DISENO-KIT §10 y la parte B de ESTADO.md, ajustado por la aclaración del ejecutor y la ronda 1
de Codex:

1. **Base y arranque**: pyproject, Ruff, mypy, pytest, AGENTS.md del kit y `arranque.yml` (los
   tests corren en GitHub Actions hasta que exista el ejecutor, R13).
2. **Fundamentos**: identidad, detector de secretos, GitHub App y `flujo pr abrir` (desde ahí los PR
   del kit los abre `flujo`, en borrador), y la **comprobación temprana** de cómo se asocia el check
   al HEAD (T016).
3. **Guardias** con tablas, instalación protegida y canarios (historia 1).
4. **Lanzador** `flujo revisar` (historia 2).
5. **Intermediario y ejecutor** (historia 3), instalados desde `instalador`. Desde ahí el kit
   verifica sus propios PR en el ejecutor.
6. **Check `flujo` real** y **pruebas de merge** (historia 4).
7. **Preset, extensión y agentes** (historia 6), porque `flujo nuevo` los instala.
8. **Plantilla CLI**, `flujo nuevo`/`doctor` y la publicadora (historia 5).
9. **Punta a punta** en `flujo-prueba` (historia 7).

Cada paso es su propio PR (puerta 2) con TDD y revisión de Codex.

## Hitos

Un solo PR de puerta 1 (este), y la ejecución en tres hitos demostrables por separado:

| Hito | Fases | Qué demuestra |
|---|---|---|
| **H1** | 1 a 4 | Guardias probadas con el agente real; la primera revisión lanzada por `flujo` |
| **H2** | 5 y 6 | Ejecutor con TDD desde el historial; puertas con evidencia completa |
| **H3** | 7 a 9 | Proyecto generado, release y reversión, y una funcionalidad de punta a punta |

Al cerrar cada hito se actualiza ESTADO.md y se decide, con las mediciones, si el siguiente sigue
igual. Los registros de merge y las mediciones empiezan como plantillas manuales y se automatizan
después.

## Riesgos y verificaciones previas

| Riesgo | Se verifica en | Si falla |
|---|---|---|
| El resultado de `pull_request_target` no queda en el HEAD del PR, o un workflow homónimo satisface el ruleset | T016 | Se rediseña R9 por PR antes de T060 |
| El bot no puede pasar un PR a borrador con su permiso `pull_requests`, o `ready_for_review`/`edited` no vuelven a correr el check | T016 | El intento pendiente en el índice sigue bloqueando por el check; se rediseña R8 por PR |
| `codex exec` no permite confirmar sandbox y aprobaciones antes de leer stdin | T035 | Canario previo con los mismos argumentos; si tampoco, `sin verificar` (R4) |
| No hay forma de quitar los conectores de claude.ai a los workers sin argumentos | T036 | Se documenta y se cambia FR-014 por PR antes de seguir |
| `ctypes` no alcanza para la tubería con DACL y SID de los dos extremos | T044 | Intermediario en C# compilado con `csc.exe` (R6) |
| El motor no está disponible para `ejecutor` sin sesión del dueño | T044 | Condición operativa documentada en ESTADO.md |
| `uv` no deja una caché utilizable sin conexión, u OSV-Scanner no funciona sin conexión | T044 | Se rediseña la fase de descarga por PR; mientras, esos pasos son "no corrió" |

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| Una cuenta de Windows más (`ejecutor`) y un servicio | El motor de contenedores da acceso al host; nadie que corra agentes puede tenerlo (FR-021) | `agentes` en el grupo del motor saltaría los permisos de Windows; Actions como ejecutor hace lento el ciclo rojo/verde |
| Dependencia `pyjwt[crypto]` en la CLI | La biblioteca estándar no firma RS256 | Implementar RSA a mano es más riesgo que una dependencia fijada y revisada |
| Instalación protegida de las guardias, registradas en la configuración gestionada, con reinstalación desde `instalador` en cada cambio | Si los hooks apuntaran al worktree o se registraran solo en el proyecto, el escritor podría cambiar o apagar la guardia que lo juzga (constitución III) | Guardias copiadas al proyecto o registradas solo en `.claude/settings.json`: las modifica el escritor |
| Dos fases en el ejecutor (descarga e instalación sin red) | Un *build backend* correría con red dentro de `uv sync` | Una sola fase con red durante la instalación |
