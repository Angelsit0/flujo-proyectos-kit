# Catálogo de herramientas del flujo

Qué usamos, para qué, con qué modelo, y qué dejamos fuera. Investigado el 2026-11-27 (datos de GitHub, documentación oficial vía Context7, comunidad vía last30days). Detalle y fuentes en [investigacion/2026-11-27-hallazgos.md](investigacion/2026-11-27-hallazgos.md).

**Veredictos** (estilo Thoughtworks Radar):

- **Adoptar**: entra al kit por defecto.
- **Probar**: se usa en un proyecto piloto antes de decidir.
- **Evaluar**: vale la pena seguirlo, pero no entra todavía.
- **Evitar**: no entra, con el motivo.

---

## 1. Regla de oro para todo lo externo

Las skills, plugins y agentes de terceros son **código que el agente obedece**: un `SKILL.md` puede traer instrucciones escondidas o scripts. Una auditoría de 2026 a 3.984 skills encontró fallos de seguridad en el 36,8 % y **76 con carga maliciosa** (robo de credenciales, ejecución de comandos). También se demostró un plugin inocente que obligaba al agente a instalar una versión maliciosa de `httpx`.

Por eso, toda herramienta externa pasa por este filtro antes de entrar:

1. **Origen conocido:** autor identificable, repo con actividad reciente y licencia clara (MIT, Apache-2.0, LGPL).
2. **Leer todo antes de instalar:** cada `SKILL.md`, cada agente, cada script y cada hook. Igual que se hizo con `last30days`.
3. **Fijar versión:** instalar desde un commit o tag concreto, nunca "lo último". Las actualizaciones se revisan como un PR.
4. **Instalar solo lo necesario:** de una colección de 190 agentes se toman los 5 que sirven, no todos.
5. **Alcance de proyecto, no global,** salvo herramientas de uso diario ya revisadas.
6. **Mucho cuidado con skills que tocan dependencias** o que ejecutan comandos de red.

Herramientas que ayudan a revisar: **NVIDIA SkillSpector** (detecta en el texto de una skill inyección de prompt, exfiltración de datos, envenenamiento de herramientas y abuso de activadores) y **skill-reach** (revisa el frontmatter, el presupuesto de tokens y los choques de vocabulario entre skills). Las dos están en **Evaluar**; ninguna reemplaza la lectura humana.

El kit tendrá un registro `herramientas.lock` con la fuente, el commit fijado, la fecha de revisión y quién la revisó.

---

## 2. Núcleo del flujo

| Herramienta | Veredicto | Para qué | Notas |
|---|---|---|---|
| **[Spec Kit](https://github.com/github/spec-kit)** v1.4.4 | **Adoptar** | Columna vertebral del SDD: constitution → specify → clarify → plan → tasks → analyze → implement → converge | 152K ★, MIT. Integraciones Claude y Codex en el mismo repo. La comunidad lo ve más fuerte en proyectos nuevos |
| **[OpenSpec](https://github.com/Fission-AI/OpenSpec)** | **Probar** | Cambios en proyectos **existentes** (brownfield) | 76K ★, MIT. La comunidad lo recomienda para brownfield. Se prueba en un cambio real sobre un repo existente y se decide con un ADR. No usar los dos a la vez en el mismo repo |
| **[BMAD Method](https://github.com/bmad-code-org/BMAD-METHOD)** | **Evitar** | — | Pesado (21 agentes) para un equipo de dos. Comentarios de la comunidad: "me dio problemas serios; las skills de Matt Pocock son mucho mejores" |
| **Context7** (MCP) | **Adoptar** (ya instalado) | Documentación actual de cualquier librería | Sin clave, a nivel de usuario |
| **[last30days](https://github.com/mvanhorn/last30days-skill)** | **Adoptar** (ya instalado, endurecido) | Qué dice la comunidad este mes: Reddit, HN, GitHub, dev.to | Fijado al commit `3fd94654`, sin cookies ni binario Rust. Desde esta red, Reddit bloquea la búsqueda directa (403) y el motor usa Arctic Shift como respaldo |
| **Workflow integrado de Spec Kit** (`.specify/workflows/speckit/workflow.yml`) | **Adoptar** | Ciclo specify → plan → tasks → implement con **puertas** `review-spec` y `review-plan` (aprobar/rechazar) | **Probado** en v1.4.4: viene de serie. Nuestras puertas humanas se apoyan en él y en las *gates* de Orca |
| **`specify bundle`** | **Probar** | Fijar en un manifiesto versionado qué preset, extensión y workflow lleva cada proyecto | **Probado** en v1.4.4: existe (`bundle build/install/validate`), pero el bundle solo trae el manifiesto; las piezas salen de un catálogo o de instalaciones locales. Sirve para **fijar versiones**, no para empaquetar el contenido |
| **Presets con `append` / `replace-section`** | **Adoptar** | Agregar secciones a las plantillas de Spec Kit sin copiarlas | **Probado**: la sección del preset aparece al final de la plantilla efectiva |
| Preset **test-first-governance** (ka-zo) | **Evaluar** | TDD con escenarios BDD/Gherkin, trazabilidad y puertas por riesgo | MIT, en el catálogo oficial de presets. Se revisa antes de usarlo |
| Extensión **spec-kit-tdd** (d0whc3r) | **Evaluar** | Rojo-verde-refactor con evidencia registrada y pruebas de mutación | MIT, pero solo 10 ★ y creada en ago-2026. El catálogo la marca "solo descubrimiento: hay que revisarla antes de instalar" |
| Extensión **ThreatSpec** | **Evaluar** | Modelado de amenazas STRIDE + IA con trazabilidad amenaza → test | MIT, 2 ★, muy nueva. Buena idea, poca madurez |
| **[codex-plugin-cc](https://github.com/openai/codex-plugin-cc)** | **Adoptar** | Usar Codex desde Claude: `/codex:review`, `/codex:adversarial-review`, `/codex:rescue` | Oficial de OpenAI, Apache-2.0, 35K ★. Último push 2026-07; revisar que siga al día con Codex CLI |

## 3. Arranque de proyectos y especificación

| Herramienta | Veredicto | Para qué | Notas |
|---|---|---|---|
| **[grill-me / grill-with-docs](https://github.com/mattpocock/skills)** (Matt Pocock) | **Adoptar** | Fase 1 (brief): te interroga decisión por decisión hasta que el plan no tenga huecos. `grill-with-docs` además genera la documentación | 334K ★, MIT. La skill más instalada (~1,5 M). Problema abierto: las respuestas no se rastrean bien hasta el PRD. Por eso su salida se pasa a `docs/brief.md` y de ahí a Spec Kit |
| Otras de Matt Pocock: `tdd`, `diagnosing-bugs`, `domain-modeling`, `codebase-design`, `handoff`, `setup-pre-commit`, `git-guardrails-claude-code` | **Probar** selectivamente | TDD y diagnóstico de bugs; `handoff` para pasar trabajo entre cuentas | `to-spec`, `implement` y `to-tickets` se solapan con Spec Kit: **no** se instalan |
| **[before-you-build](https://github.com/wshobson/agents/tree/main/plugins/before-you-build)** | **Probar** | Pre-mortem: riesgos del producto antes de gastar tiempo programando | Solo Markdown (sin scripts), fácil de auditar |

## 4. Agentes especializados

| Herramienta | Veredicto | Para qué | Notas |
|---|---|---|---|
| **[wshobson/agents](https://github.com/wshobson/agents)** | **Adoptar selectivamente** | Agentes y skills escritos **una vez** en Markdown, con adaptadores que generan el formato de Claude Code **y de Codex**, y que mapean `opus`/`sonnet`/`haiku` a los modelos de cada herramienta | 43K ★, MIT, CI que valida cada formato y evaluaciones publicadas. Es justo el problema que tenemos: mismos agentes en Claude y Codex. Plugins útiles: `security-scanning`, `tdd-workflows`, `comprehensive-review`, `c4-architecture`, `accessibility-compliance`, `database-design`, `observability-monitoring` |
| **[obra/superpowers](https://github.com/obra/superpowers)** | **Probar** solo 2 skills | `verification-before-completion` (el agente no puede decir "listo" sin evidencia) y `systematic-debugging` | 328K ★, MIT. El flujo completo (brainstorm → plan → ejecutar) **choca** con Spec Kit. Queja frecuente de la v7: demasiadas preguntas |
| **[tdd-guard](https://github.com/nizos/tdd-guard)** | **Probar** | Hook que **bloquea** al agente si escribe código sin un test que falle. Compatible con Claude Code, **Codex** y Copilot CLI; Vitest, Jest, pytest, Go, Rust, PHPUnit, RSpec… | 2,4K ★, MIT. Valida con un modelo (se elige uno rápido o uno más capaz): cuesta tokens y no es 100 % determinista. Se compara con nuestro hook determinista (tests protegidos + evidencia de la ejecución en rojo) y se decide con un ADR |
| VoltAgent awesome-claude-code-subagents, awesome-codex-subagents | **Evaluar** | Catálogo de ideas | Calidad desigual. Se usan como inspiración, no se instalan |

Regla de modelos para nuestros agentes (se declara en el agente y Orca lo respeta al lanzar el worker):

| Trabajo | Claude | Codex |
|---|---|---|
| Spec, arquitectura, revisión final, seguridad | `opus` + esfuerzo `high` | modelo principal + `high` |
| Escribir tests e implementar | `sonnet` (`opus` si es complejo) | modelo principal + `medium` |
| Búsquedas, lectura de docs, inventarios | `haiku` | modelo ligero + `low` |

## 5. Documentación y memoria del proyecto

| Herramienta | Veredicto | Para qué | Notas |
|---|---|---|---|
| **El "cerebro"** (`docs/cerebro/` en Markdown) | **Adoptar** | Reglas, decisiones con fecha, pendientes, glosario | Memoria del proyecto en el repo, legible por cualquier agente y cuenta. El kit lo trae de serie con su protocolo `COMO-ACTUALIZAR.md` |
| **Obsidian** + **[obsidian-skills](https://github.com/obsidianmd/obsidian-skills)** | **Adoptar** | Abrir `docs/` como bóveda: enlaces entre decisiones, vista de grafo, búsqueda. Las skills enseñan a Claude y Codex los enlaces `[[...]]`, callouts, propiedades, Canvas y Bases | 54K ★, MIT, del equipo de Obsidian. Obsidian es gratis para uso personal. La bóveda **es** la carpeta `docs/`: no se duplica nada |
| **[graphify](https://github.com/Graphify-Labs/graphify)** | **Probar** en repos existentes | Convierte código, docs, esquemas SQL y PDF en un grafo consultable; exporta a Obsidian | 154K ★, Apache-2.0. **Ojo:** su instalador añade reglas a CLAUDE.md y un hook antes de cada Glob/Grep. Se revisa y se instala por proyecto, no global. Útil para entender repos grandes o heredados |

## 6. Diseño de interfaces

| Herramienta | Veredicto | Para qué | Notas |
|---|---|---|---|
| **Codex `$imagegen`** (gpt-image-2) | **Adoptar** | Mockups, wireframes, iconos, ilustraciones, imágenes de producto | Viene activado en Codex. Gasta cuota 3-5 veces más rápido: úsalo en las pantallas clave |
| **[shadcn/ui](https://github.com/shadcn-ui/ui)** + Tailwind | **Adoptar** | Componentes cuyo código queda en tu repo | 129K ★, MIT. **MCP oficial** incluido en su CLI (`npx shadcn@<versión> mcp init --client claude`, con la versión **fijada**, nunca `@latest`): el agente busca e instala componentes reales de registros en vez de inventarlos. Cada componente copiado anota origen y versión |
| Storybook | **Evaluar** | Catálogo de estados de cada componente | Útil con muchos componentes; poca evidencia reciente con agentes |
| **Navegador integrado de Orca** | **Adoptar** | Capturas de la interfaz y comparación con el mockup | Ya está en Orca, sin instalar nada |
| **Playwright + axe-core** | **Adoptar** | Pruebas end-to-end y de accesibilidad en CI | Fijar navegador y sistema para que las capturas sean estables |
| **Figma MCP** | **Evaluar** | Si el diseño se hace en Figma: leer tokens y componentes | Disponible en esta sesión |
| Design tokens (formato DTCG `tokens.json`) | **Adoptar** | Colores, tipos y espacios en un único archivo para el diseño y el código | Estándar estable desde oct-2025 |

## 6.1 Arquitectura y stack

Detalle por tipo de proyecto en [ARQUITECTURAS.md](ARQUITECTURAS.md).

| Herramienta | Veredicto | Para qué |
|---|---|---|
| **Mermaid** (C4 en Markdown) | **Adoptar** | Diagramas de contexto y contenedores dentro de los docs; GitHub los muestra |
| **Structurizr DSL** + su MCP | **Probar** | Modelos C4 con varias vistas; el MCP valida el modelo y detecta desvíos |
| **import-linter** (Python) / **dependency-cruiser** (TS) | **Adoptar** | Que CI falle si un módulo importa lo que no debe |
| **uv + Ruff + ty/Pyright** | **Adoptar** (Python) | Entornos, lint, formato y tipos. Astral (ahora de OpenAI) dijo que seguirán siendo MIT |
| **pnpm + ESLint o Biome + tsc estricto** | **Adoptar** (TypeScript) | Dependencias, lint y tipos. ESLint o Biome se decide con un ADR: la evidencia reciente es escasa |
| **Vitest / pytest + Hypothesis** | **Adoptar** | Unidad, integración y pruebas de propiedades |
| **Better Auth** / **Keycloak** | **Adoptar** según el caso | Autenticación sin inventarla (guía en ARQUITECTURAS § 3) |
| **Tauri 2** / **Expo** | **Adoptar** como valor por defecto | Escritorio y móvil |

## 6.2 Despliegue, observabilidad y secretos

| Herramienta | Veredicto | Para qué | Notas |
|---|---|---|---|
| **Docker + Compose** | **Adoptar** | La misma imagen en staging y producción | Base de todo lo demás |
| **[Coolify](https://github.com/coollabsio/coolify)** | **Probar** | Plataforma autoalojada tipo Heroku en tu propio VPS: deploys desde git, bases de datos, backups, certificados | 67K ★, Apache-2.0, muy activo. La v5 está en camino (la petición con más votos) |
| **[Kamal](https://github.com/basecamp/kamal)** | **Probar** | Deploy sin panel: Docker por SSH, sin tiempo de caída | 14,8K ★, MIT. Más simple y transparente, sin interfaz web |
| Dokploy | **Evaluar** | Alternativa a Coolify | 39K ★, pero licencia **no estándar**: revisarla antes |
| **OpenTelemetry** | **Adoptar** | Trazas, métricas y logs en un estándar abierto, sin atarse a un proveedor | Collector Apache-2.0 |
| SigNoz / Sentry autoalojado | **Evaluar** | Paneles y rastreo de errores | Licencias no OSI o mixtas: revisar qué parte es libre |
| **[SOPS](https://github.com/getsops/sops)** + age | **Adoptar** | Secretos **cifrados** dentro del repo; solo quien tiene la clave los lee | 24K ★, proyecto de la CNCF |
| [Infisical](https://github.com/Infisical/infisical) | **Evaluar** | Gestor de secretos con panel, para equipos o muchos entornos | 31K ★ |
| Postgres: copias de seguridad **y prueba de restauración** automática | **Adoptar** | Un backup que nunca restauraste no es un backup | Parte del runbook |

**Regla de secretos nueva:** nunca se pega una clave en un prompt. En 2026, unos investigadores sembraron credenciales en 2 millones de peticiones a IA y detectaron a terceros (los "routers" de prompts) usándolas. Además, 1.122 repos públicos tenían secretos en `.claude/settings.local.json`.

## 6.3 Servidores MCP: pocos y conocidos

Cada MCP agrega herramientas al contexto (más tokens, más confusión) y es una puerta de entrada. La comunidad coincide en que casi nadie lo usa bien. Por eso el kit trae **un juego mínimo**:

| MCP | Veredicto | Motivo |
|---|---|---|
| **Context7** | **Adoptar** | Documentación actual |
| **shadcn** (oficial) | **Adoptar** en proyectos con interfaz | Componentes reales |
| **[Playwright MCP](https://github.com/microsoft/playwright-mcp)** | **Probar** | 40K ★, Apache-2.0. Solo si el navegador de Orca no alcanza |
| GitHub MCP | **Evitar** por defecto | El agente ya usa `gh`; el MCP suma herramientas sin necesidad |
| Structurizr MCP | **Probar** | Solo si se usa Structurizr |
| Cualquier otro | Pasa por la regla de oro (§ 1) | Fijado, revisado y por proyecto |

## 7. Seguridad y calidad (en el repo y en CI)

| Herramienta | Veredicto | Dónde |
|---|---|---|
| **Gitleaks** | **Adoptar** | pre-commit + CI: bloquea secretos |
| **Semgrep** (Community) | **Adoptar** | CI: patrones inseguros |
| **OSV-Scanner v2** | **Adoptar** (piloto) | CI: dependencias. Es el único escáner de dependencias del piloto. Tiene que ser **v2 o posterior** (la v1 no lee `uv.lock`), y el check falla si no encuentra ningún lockfile |
| **Trivy** | **Adoptar** después del piloto | CI: contenedores e infraestructura, cuando el proyecto los tenga |
| **`actions/dependency-review-action`** | **Probar** | CI: bloquea en el PR dependencias con vulnerabilidades o licencias no permitidas (`allow-licenses`; `deny-licenses` está obsoleta). **En repos privados necesita GitHub Advanced Security**: si no está, se usa un inventario local de licencias y el check se muestra como "no corrió" |
| **`claude plugin eval`** | **Adoptar** | Pruebas de las skills del kit: cada caso 3 veces con la skill y 3 sin ella; se borra la skill que no aporta |
| promptfoo | **Evaluar** | Evals de prompts y LLM en CI para productos con IA dentro (27,7K ★) |
| **Dev container de referencia de Anthropic** | **Adoptar** (perfil `aislado`) | Usuario no root + firewall que niega todo por defecto; el único lugar donde se permite trabajar sin preguntas de permisos |
| **[zizmor](https://github.com/zizmorcore/zizmor)** | **Adoptar** | CI: audita los workflows de GitHub Actions (inyección, permisos excesivos, Actions sin fijar). 7,2K ★, MIT |
| [harden-runner](https://github.com/step-security/harden-runner) | **Probar** | CI: limita y registra a qué se conecta cada job. Apache-2.0 |
| **Dependabot** (incluye `github-actions`) | **Adoptar** | Actualizaciones, incluidas las Actions fijadas por SHA |
| **OpenSSF Scorecard** | **Adoptar** | CI semanal: postura del repo |
| **mutmut** (Python) / **StrykerJS** (JS/TS) | **Adoptar** en módulos críticos | Pruebas de mutación |
| `/security-review` de Claude o `@codex security review` | **Probar** (después del piloto) | Encargo de seguridad para **el** revisor de la otra familia, no un segundo revisor |
| **CODEOWNERS** sobre `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.codex/`, `.agents/` | **Adoptar** | Un archivo de contexto puede secuestrar al agente: los cambios a esos archivos siempre los revisa una persona |
| Ajuste `"attribution": false` en `.claude/settings.json` | **Adoptar** | Quita `Co-Authored-By` desde la fuente: es un ajuste, no una regla que el agente puede olvidar |

## 8. Orquestación

Ver [ORCA.md](ORCA.md). Resumen: **Orca se queda** como centro de mando.

| Herramienta | Veredicto | Motivo |
|---|---|---|
| **[Orca](https://github.com/stablyai/orca)** | **Adoptar** | MIT, 142K ★, actualizado hoy (v1.4.280), funciona en **Windows**, cuentas gestionadas de Claude y Codex, tareas con dependencias, puertas de decisión, modelo y esfuerzo por worker, worktrees, automatizaciones, navegador integrado |
| Claude Code Projects (coordinador nuevo) | **Evaluar** | Beta **solo en la nube**: no ve tu red local ni tus servicios internos. Cada hilo cuenta como una sesión completa de tu plan |
| Agent Teams de Claude Code | **Evaluar** | Experimental, solo Claude, sin Codex |
| Conductor | **Evitar** | Solo macOS |
| Claude Squad | **Evitar** | Depende de tmux (en Windows exige WSL) |
| Vibe Kanban | **Evitar** | En retirada, ahora lo mantiene la comunidad |
| Nimbalyst (antes Crystal) | **Evaluar** | Multiplataforma, pero con menos orquestación que Orca |

## 9. Plataformas para no construir desde cero

No son herramientas del kit: son **lugares donde buscar** en la Fase 1.5 de [FLUJO.md](FLUJO.md). Cada candidato se puntúa con la tabla de esa fase.

| Dónde buscar | Qué se encuentra |
|---|---|
| `gh search repos` (por tema, lenguaje, estrellas y actividad) | Librerías y aplicaciones completas |
| awesome-selfhosted, openalternative.co | Alternativas open source a productos comerciales |
| Ecosistemas de plataformas (por ejemplo, los módulos revisados de una comunidad como OCA para ERP) | Extensiones mantenidas por la comunidad, en vez de tiendas de apps sin revisión |
| last30days sobre cada candidato | Problemas reales de este mes, no marketing |
| Context7 | Calidad y vigencia de la documentación |

Categorías típicas de plataformas que conviene considerar **antes** de construir: ERP (gestión), CMS (contenido), eCommerce, autenticación (proveedor de identidad), paneles de administración, motores de flujos y automatización. Regla general recogida de la comunidad: los **módulos de tiendas de apps sin revisión** suelen tener calidad dudosa; se prefieren los del ecosistema que revisa código en público.
