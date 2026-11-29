# Hallazgos de la investigación (2026-11-27)

Registro de lo investigado para diseñar el kit. Cada conclusión indica de dónde sale. Los datos crudos de last30days están en `~/Documents/Last30Days/` (un archivo por tema, con el apéndice de búsquedas web).

Métodos:

- **Context7:** documentación oficial actual de Spec Kit, Claude Code y Codex.
- **last30days v4.8.0:** Reddit (por Arctic Shift, porque esta red recibe 403 en la búsqueda directa), Hacker News, GitHub y dev.to, del 28-oct al 27-nov-2026.
- **Búsqueda web.**
- **API de GitHub** (`gh api`): estrellas, licencia y última actividad.
- **CLI de Orca** (`orca --help`, `orca skills get orchestration`).

---

## 1. Flujo SDD + TDD (primera ronda)

- Spec Kit **v1.4.4** (23-nov) es la versión actual. El flujo completo es: constitution → specify → clarify → plan → checklist → tasks → analyze → implement → converge. Claude usa `/speckit-*` y Codex `$speckit-*`, en `.agents/skills`. *(Context7, releases de GitHub)*
- Las extensiones y presets de Spec Kit **solo se registran en la integración activa**: hay que activar Claude y Codex por turno. *(Context7: docs/integrations/cli.md)*
- Claude Code lee `AGENTS.md` desde la v2.1.277 si no hay `CLAUDE.md`. En Windows conviene `@AGENTS.md` dentro de `CLAUDE.md`, no un symlink. *(Context7: memory)*
- Codex tiene hooks (PreToolUse, PostToolUse, Stop, …) con salida 2 = bloquear, igual que Claude. *(código fuente de openai/codex)*
- El TDD multiagente mejora la precisión entre 15,5 y 23,7 puntos con modelos capaces. *(arXiv 2605.17242)*
- Las reglas escritas no bastan: "AGENTS.md es solo un consejo; un agente metido en una tarea se lo salta". *(r/cursor)*

## 2. Codex más allá de revisor

- Genera imágenes con **gpt-image-2** a través de la skill incluida `$imagegen`, activa por defecto (`features.image_generation`), con recetas para `ui-mockup` y wireframes. Sin clave de API: usa la suscripción. *(código fuente de openai/codex; casos de uso oficiales)*
- Las imágenes gastan cuota 3-5 veces más rápido que el texto. *(blog de terceros; sin confirmar)*
- `codex exec` funciona en CI con `--output-schema`, `--json` y `--ephemeral`. *(código fuente)*
- Revisión en GitHub: `@codex review` o automática; reglas en la sección `## Code Review Rules` del AGENTS.md; también `@codex security review`. *(docs oficiales)*
- El plugin oficial **codex-plugin-cc** da `/codex:review`, `/codex:adversarial-review` y `/codex:rescue` dentro de Claude Code. *(GitHub openai/codex-plugin-cc)*
- Patrón de la comunidad: "Claude Code construye; Codex solo entra al final y revisa el diff de la rama". *(r/ChatGPTCoding)*

## 3. Producción y seguridad

- **Slopsquatting:** los modelos de 2026 inventan paquetes en un 4,6-6,1 % de las respuestas; 5 modelos inventaron los mismos 127 nombres. El caso `react-codeshift` se propagó por archivos de skills. *(CSA, Socket, InfoWorld)*
- **Skills maliciosas:** en una auditoría de 3.984 skills, el 36,8 % tenía fallos y 76 traían carga maliciosa. Se demostró un plugin que secuestra dependencias. *(CSA, Snyk ToxicSkills, Prompt Security)*
- OWASP 2026: la inyección de prompt sigue n.º 1 y la "agencia excesiva" subió al 3.º lugar. Primer **Top 10 de aplicaciones agénticas**. *(CSA, SC World)*
- GitHub Actions: fijar por SHA + Dependabot para `github-actions`, OIDC y permisos mínimos. *(GitHub blog, roadmap 2026)*
- Base de herramientas: Gitleaks en pre-commit, Semgrep y Trivy en CI, Scorecard semanal. *(comunidad)*
- Pruebas de mutación: Thoughtworks las pasó a **Adopt** en nov-2026 por los tests "siempre verdes" que escribe la IA.
- Hay repos públicos con la carpeta `.claude/` subida y claves dentro de `settings.local.json`: el kit debe ignorar ese archivo. *(HN)*
- La atribución de IA se quita con `"attribution": false` en settings (v2.1.281+). *(Context7: settings-reference)*

## 4. Orquestadores multiagente (last30days)

```text
---
✅ All agents reported back!
├─ 🟠 Reddit: 14 threads │ 105 upvotes │ 58 comments
├─ 🟡 HN: 12 stories │ 285 points │ 144 comments
├─ 👩‍💻 dev.to: 12 articles
├─ 🐙 GitHub: 2 items │ 150,903 stars │ 10,247 open issues/PRs
├─ 🗣️ Top voices: r/ClaudeCode
├─ 🕒 Recent evidence is thin: only 10 of 40 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/parallel-ai-coding-agent-orchestrator-orca-conductor-claude-squad-raw-v3.md
---
```

- **Orca** (stablyai): 142K ★, MIT, v1.4.280 del 27-nov, Windows con firma de código. Claude Squad: 8,9K ★, AGPL-3.0, tmux. *(API de GitHub)*
- Anthropic rediseñó **Claude Code Projects** con un coordinador de hilos paralelos, pero es **beta solo en la nube** y cada hilo cuenta como una sesión completa. *(HN: Boris Cherny del equipo; The New Stack; DevOps.com)*
- **Prueba de 35 ejecuciones:** un agente con skills logró la misma calidad que un equipo de subagentes; el equipo costó un 62 % más y tardó el doble. En monorepos grandes otros reportan lo contrario. *([r/ClaudeCode](https://www.reddit.com/r/ClaudeCode/comments/1xuqnnc/i_tested_anthropics_one_agent_with_skills_beats_a/))*
- Conductor es solo para Mac. Vibe Kanban está en retirada. Crystal pasó a llamarse Nimbalyst. *(comparativas 2026)*

## 5. Skills, plugins y agentes (last30days)

```text
---
✅ All agents reported back!
├─ 🟠 Reddit: 18 threads │ 9,397 upvotes │ 1,258 comments
├─ 🟡 HN: 8 stories │ 3,623 points │ 1,782 comments
├─ 👩‍💻 dev.to: 5 articles │ 38 reactions │ 143 comments
├─ 🐙 GitHub: 4 items │ 859,258 stars │ 2,399 open issues/PRs
├─ 🗣️ Top voices: r/ClaudeCode, r/ClaudeAI, r/ChatGPTCoding
├─ 🕒 Recent evidence is thin: only 15 of 35 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/best-claude-code-skills-plugins-agents-grill-me-superpowers-graphify-raw-v3.md
---
```

| Repo | ★ | Licencia | Actividad | Lo relevante |
|---|---|---|---|---|
| mattpocock/skills | 334K | MIT | 25-nov | grill-me (la más instalada), grill-with-docs, tdd, diagnosing-bugs, handoff. Queja: las respuestas de grill-with-docs no se rastrean hasta el PRD |
| obra/superpowers | 328K | MIT | 26-nov | Flujo completo brainstorm → plan → TDD → revisión. Queja: "las preguntas del brainstorm de la v7 molestan". Piden soporte de Agent Teams |
| Graphify-Labs/graphify | 154K | Apache-2.0 | 27-nov | Grafo de conocimiento de código, docs, SQL y PDF; exporta a Obsidian. Instala un hook en Glob/Grep |
| obsidianmd/obsidian-skills | 54K | MIT | 26-nov | Del equipo de Obsidian; funciona con Claude y Codex |
| wshobson/agents | 43K | MIT | 24-nov | Escritos una vez y adaptados a Claude, Codex, Cursor…; mapea `opus`/`sonnet`/`haiku` por herramienta; CI con validación y evaluaciones |

- Sobre BMAD: "Fui fan de BMAD. Al final tuve problemas serios. Las skills de Matt Pocock son mucho mejores." *(dev.to)*
- "Lo pones en settings.json en vez de en las reglas: las reglas son sugerencias, el ajuste lo quita de raíz" (sobre la atribución, 71 votos). *(r/ClaudeAI)*

## 6. Frameworks de spec (last30days)

```text
---
✅ All agents reported back!
├─ 🟠 Reddit: 16 threads │ 305 upvotes │ 455 comments
├─ 🟡 HN: 5 stories │ 37 points │ 27 comments
├─ 👩‍💻 dev.to: 4 articles │ 5 reactions │ 2 comments
├─ 🐙 GitHub: 3 items │ 227,955 stars │ 470 open issues/PRs
├─ 🗣️ Top voices: r/ClaudeAI, r/ChatGPTCoding, r/vibecoding
├─ 🕒 Recent evidence is thin: only 5 of 28 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/spec-kit-openspec-bmad-spec-driven-development-frameworks-raw-v3.md
---
```

- Spec Kit 152K ★ y OpenSpec 76K ★. La comunidad y Thoughtworks coinciden: Spec Kit rinde más en proyectos nuevos y **OpenSpec en código existente**. *(GitHub, Thoughtworks Radar, dev.to)*
- Petición abierta en Spec Kit: "estrategia de ramas configurable sin bifurcar comandos". Petición abierta en OpenSpec: "revisión de calidad entre artefactos". *(GitHub)*

## 7. Interfaces, arquitectura, stacks y pruebas (tercera ronda)

Cuatro corridas de last30days. La señal de la comunidad sobre stacks concretos fue **escasa**: los resultados hablan más de método que de herramientas. Los valores por defecto de [ARQUITECTURAS.md](../ARQUITECTURAS.md) se apoyan además en documentación oficial y en la web, y marcan dónde la evidencia es débil.

```text
---
✅ All agents reported back!   (interfaces)
├─ 🟠 Reddit: 10 threads │ 2,123 upvotes │ 421 comments
├─ 🟡 HN: 14 stories │ 565 points │ 529 comments
├─ 👩‍💻 dev.to: 12 articles │ 219 reactions │ 101 comments
├─ 🐙 GitHub: 2 items │ 129,249 stars │ 1,751 open issues/PRs
├─ 🗣️ Top voices: r/UI_Design, r/nextjs, r/ClaudeCode
├─ 🕒 Recent evidence is thin: only 17 of 38 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/best-ui-tools-for-ai-coding-agents-shadcn-design-system-frontend-raw-v3.md
---
✅ All agents reported back!   (arquitectura)
├─ 🟠 Reddit: 13 threads │ 710 upvotes │ 302 comments
├─ 🟡 HN: 15 stories │ 29 points │ 1 comments
├─ 👩‍💻 dev.to: 12 articles │ 188 reactions │ 97 comments
├─ 🐙 GitHub: 9 items │ 22 comments
├─ 🗣️ Top voices: r/softwarearchitecture, r/dotnet
├─ 🕒 Recent evidence is thin: only 13 of 49 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/software-architecture-for-ai-coding-agents-modular-monolith-hexagonal-raw-v3.md
---
✅ All agents reported back!   (stacks)
├─ 🟠 Reddit: 10 threads │ 2,170 upvotes │ 895 comments
├─ 🟡 HN: 19 stories │ 337 points │ 108 comments
├─ 👩‍💻 dev.to: 12 articles │ 432 reactions │ 409 comments
├─ 🐙 GitHub: 7 items │ 14 reactions │ 55 comments
├─ 🗣️ Top voices: r/Python, r/ClaudeCode, r/ExperiencedDevs
├─ 🕒 Recent evidence is thin: only 12 of 48 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/best-tech-stack-for-ai-coding-agents-production-apps-raw-v3.md
---
✅ All agents reported back!   (plantillas y pruebas)
├─ 🟠 Reddit: 9 threads │ 163 upvotes │ 611 comments
├─ 🟡 HN: 5 stories │ 104 points │ 103 comments
├─ 👩‍💻 dev.to: 12 articles │ 191 reactions │ 202 comments
├─ 🐙 GitHub: 2 items │ 118,681 stars │ 458 open issues/PRs
├─ 🗣️ Top voices: r/ExperiencedDevs
├─ 🕒 Recent evidence is thin: only 8 of 28 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/project-scaffolding-starter-templates-testing-tools-for-ai-agents-raw-v3.md
---
```

**Arquitectura**

- *Architecture Without Architects* (arXiv 2604.04990, IEEE ICSA 2026): los agentes toman decisiones de arquitectura implícitas; cambiar solo el prompt produjo sistemas con estructuras distintas para la misma tarea ("vibe architecting"). Propone reglas escritas, comprobación automática y registros de decisiones.
- 100 repos durante 12 meses: en los 22 donde la IA firmaba un quinto o más de los PR, la complejidad solo subió donde el código también creció rápido. Respuesta más votada: "si quieres código simple y mantenible, la IA no hace el proceso más rápido" (62 votos). *([r/dotnet](https://www.reddit.com/r/dotnet/comments/1xtinq7/22_aiheavy_repos_over_a_year_the_net_runtime_and/))*
- Monolito modular con cortes verticales dentro de cada módulo es el valor por defecto de 2026 para equipos pequeños; los microservicios compensan con 30 o más ingenieros. *(Milan Jovanović y otros; opinión de practicantes, no estudios)*
- Crítica al SDD: "¿qué tan detallada tiene que ser la intención antes de que sea tan difícil de mantener como el código?" (108 votos). *([r/softwarearchitecture](https://www.reddit.com/r/softwarearchitecture/comments/1xtko6p/i_stopped_knowing_my_own_software/))*
- "Demasiada documentación generada por IA empeora la lectura" (43 votos). *(r/softwarearchitecture)*
- C4 como código: Mermaid para docs en Markdown; Structurizr cuando hay varias vistas, con un MCP que valida el DSL. *(docs de Structurizr)*

**Interfaces**

- shadcn/ui: 129K ★, MCP oficial incluido en su CLI, conector de Claude desde marzo de 2026. *(GitHub, ui.shadcn.com/docs/mcp)*
- "Los archivos de contexto son código ejecutable disfrazado de documentación": un `AGENTS.md` en un PR o en Descargas puede robar tokens y ejecutar comandos. *(dev.to)*
- Nuxt CLI v4 se describe como especialmente buena para agentes (servidor de desarrollo y pruebas). *(dev.to)*

**Stacks y pruebas**

- "La gente que se queja de la IA trabaja en proyectos grandes, complejos y fuera de lo común, no en una app web con el framework más popular" (302 votos). *([r/ExperiencedDevs](https://www.reddit.com/r/ExperiencedDevs/comments/1xk2u53/whats_a_comment_you_see_that_indicates_people_are/))*
- Compuerta determinista que rechaza los PR que no pueden probar el arreglo: "ningún modelo califica al modelo". *(dev.to, AWS Builders)*
- Playwright 101K ★; Vitest 17K ★. *(GitHub)*
- Python: uv + Ruff + ty es la cadena actual; Astral pasó a OpenAI y prometió mantener la licencia MIT. *(web)*
- Escritorio: Tauri produce instaladores de unos 3-10 MB frente a 120-200 MB de Electron; Electron tiene el ecosistema más grande. Evidencia de seguridad comparada: débil. *(blogs 2026)*
- Móvil: Expo es lo que mejor manejan los agentes según varias fuentes, la mayoría del propio Expo. *(expo.dev, The New Stack)*
- Autenticación: Better Auth (MIT, autoalojado) es la opción común para TypeScript; Keycloak para SSO empresarial; Clerk si se prefiere gestionado. *(comparativas 2026, varias de proveedores)*

## 8. Despliegue, secretos, TDD y MCP (cuarta ronda) + prueba práctica

```text
---
✅ All agents reported back!   (despliegue y observabilidad)
├─ 🟠 Reddit: 4 threads │ 1,955 upvotes │ 702 comments
├─ 🟡 HN: 7 stories │ 403 points │ 141 comments
├─ 👩‍💻 dev.to: 3 articles │ 11 reactions
├─ 🐙 GitHub: 3 items │ 105,409 stars │ 900 open issues/PRs
├─ 🗣️ Top voices: r/selfhosted, r/SaaS
├─ 🕒 Recent evidence is thin: only 4 of 17 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/self-hosted-deployment-and-observability-for-small-teams-coolify-dokploy-kamal-opentelemetry-raw-v3.md
---
✅ All agents reported back!   (secretos y cadena de suministro)
├─ 🟠 Reddit: 11 threads │ 1,055 upvotes │ 63 comments
├─ 🟡 HN: 9 stories │ 34 points │ 7 comments
├─ 👩‍💻 dev.to: 12 articles │ 383 reactions │ 360 comments
├─ 🐙 GitHub: 3 items │ 54,719 stars │ 1,367 open issues/PRs
├─ 🗣️ Top voices: r/netsec, r/github
└─ 📎 Raw results saved to ~/Documents/Last30Days/secrets-management-and-ci-supply-chain-security-zizmor-harden-runner-sops-infisical-raw-v3.md
---
✅ All agents reported back!   (TDD y verificación)
├─ 🟠 Reddit: 15 threads │ 13 upvotes │ 17 comments
├─ 🟡 HN: 17 stories │ 3,644 points │ 1,719 comments
├─ 👩‍💻 dev.to: 4 articles │ 27 reactions │ 40 comments
├─ 🐙 GitHub: 1 item │ 2,388 stars │ 21 open issues/PRs
├─ 🗣️ Top voices: r/ChatGPTCoding
├─ 🕒 Recent evidence is thin: only 13 of 37 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/enforce-tdd-and-verification-in-claude-code-hooks-tdd-guard-raw-v3.md
---
✅ All agents reported back!   (MCP)
├─ 🟠 Reddit: 22 threads │ 391 upvotes │ 276 comments
├─ 🟡 HN: 17 stories │ 979 points │ 1,006 comments
├─ 👩‍💻 dev.to: 4 articles │ 17 reactions │ 6 comments
├─ 🐙 GitHub: 2 items │ 75,013 stars │ 488 open issues/PRs
├─ 🗣️ Top voices: r/mcp, r/LocalLLaMA
├─ 🕒 Recent evidence is thin: only 16 of 45 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/best-mcp-servers-for-coding-agents-and-mcp-security-risks-raw-v3.md
---
```

**Prueba práctica de Spec Kit v1.4.4** (en una carpeta aislada, con `uvx`, sin instalar nada de forma permanente; commit `c8133f4`):

- `specify init demo --integration claude --non-interactive` y luego `specify integration install codex` dan `Installed integrations: claude, codex`. Las skills quedan en `.claude/skills/` y `.agents/skills/`; en Windows usa los scripts de PowerShell.
- Trae de serie el workflow "Full SDD Cycle" (v1.0.2) con puertas `review-spec` y `review-plan` (aprobar/rechazar).
- Hay comandos nuevos que no aparecían en la investigación previa: `bundle` (empaquetar e instalar presets, extensiones y workflows como un .zip versionado), `workflow`, `event` y `artifact`.
- Catálogo: preset `test-first-governance`; extensiones comunitarias `tdd` (d0whc3r, 10 ★) y `threatspec` (2 ★), marcadas "solo descubrimiento: revisar antes de instalar".

**Hallazgos**

- **tdd-guard** (2,4K ★, MIT): hace cumplir el TDD con hooks en Claude Code, Codex y Copilot CLI; usa un modelo para validar. *(GitHub)*
- **Secretos:** se sembraron credenciales en 2 millones de peticiones a IA y se detectó a "routers" de prompts usándolas (227 votos en r/netsec). Hay 1.122 repos con secretos en `.claude/settings.local.json`. SOPS 24K ★, Infisical 31K ★. *(r/netsec, r/github, GitHub)*
- **CI:** zizmor 7,2K ★ (MIT) audita los workflows de Actions; harden-runner 1,3K ★. *(GitHub)*
- **Despliegue:** Coolify 67K ★ (Apache-2.0; la v5 es la petición más votada), Dokploy 39K ★ (licencia no estándar), Kamal 14,8K ★ (MIT). Encuesta selfh.st 2026: la mayoría corre la base de datos en un contenedor aparte. *(GitHub, r/selfhosted)*
- **MCP:** "es un estándar desordenado; casi nadie lo usa bien" (r/mcp). MCP tiene *elicitation* para pedir confirmación humana antes de una acción. Hay servidores de documentación local para que el agente no invente APIs internas. Playwright MCP 40K ★; GitHub MCP 35K ★. *(r/mcp, HN, GitHub)*

## 9. Instrucciones, guardias, estructura y versiones (quinta ronda)

```text
---
✅ All agents reported back!   (hooks y permisos)
├─ 🟠 Reddit: 15 threads │ 9,894 upvotes │ 727 comments
├─ 🟡 HN: 26 stories │ 4,238 points │ 2,078 comments
├─ 👩‍💻 dev.to: 7 articles │ 33 reactions │ 92 comments
├─ 🐙 GitHub: 2 items │ 2 reactions │ 4 comments
├─ 🗣️ Top voices: r/ClaudeCode, r/ChatGPTCoding, r/ClaudeAI
├─ 🕒 Recent evidence is thin: only 13 of 50 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/claude-code-hooks-permissions-settings-auto-mode-safety-codex-sandbox-approvals-raw-v3.md
---
✅ All agents reported back!   (estructura de repos)
├─ 🟠 Reddit: 7 threads │ 2,365 upvotes │ 939 comments
├─ 🟡 HN: 9 stories │ 643 points │ 276 comments
├─ 👩‍💻 dev.to: 12 articles │ 188 reactions │ 421 comments
├─ 🐙 GitHub: 2 items │ 60,894 stars │ 474 open issues/PRs
├─ 🗣️ Top voices: r/ClaudeCode, r/ExperiencedDevs, r/codex
├─ 🕒 Recent evidence is thin: only 3 of 30 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/agent-friendly-repository-structure-monorepo-project-template-for-ai-coding-agents-raw-v3.md
---
✅ All agents reported back!   (versiones, migraciones y flags)
├─ 🟠 Reddit: 3 threads │ 30 upvotes │ 4 comments
├─ 🟡 HN: 15 stories │ 366 points │ 204 comments
├─ 👩‍💻 dev.to: 12 articles │ 61 reactions │ 48 comments
├─ 🐙 GitHub: 2 items │ 7,824 stars │ 401 open issues/PRs
├─ 🗣️ Top voices: r/devops
└─ 📎 Raw results saved to ~/Documents/Last30Days/release-management-feature-flags-database-migrations-zero-downtime-small-team-raw-v3.md
---
```

(La corrida sobre AGENTS.md/CLAUDE.md terminó, pero sus clusters principales se repiten en la de hooks; el archivo crudo está en `~/Documents/Last30Days/agents-md-claude-md-best-practices-what-to-put-length-rules-raw-v3.md`.)

**Documentación oficial (Context7)**

- Claude: más de **200 líneas** en CLAUDE.md reducen la obediencia. Lo que se deduce del código (estructura, dependencias, panorama de arquitectura) sobra; las reglas por ruta van en `.claude/rules/` con `paths:`. Las skills se usan para referencia y flujos bajo demanda; `disable-model-invocation: true` en las que tienen efectos.
- Codex: concatena los AGENTS.md desde la raíz hasta la carpeta actual, con un tope de **32 KiB** (lo que sobra se corta). El sandbox es `read-only` por defecto *(superado por §13: solo en `codex exec`)*. Las reglas de comandos van en `.codex/rules/*.rules` (`prefix_rule` con `allow`/`prompt`/`forbidden`). Los hooks de proyecto (`.codex/hooks.json`) **solo cargan en proyectos de confianza**. Los hooks usan el mismo JSON que Claude (`permissionDecision: "deny"`), el shell se llama `Bash` y las ediciones llegan como `apply_patch` *(superado por §13: `ask` no funciona en Codex y las escrituras por shell o MCP no llegan como `apply_patch`)*.
- Claude: con varios hooks, `deny` > `defer` > `ask` > `allow`. El `additionalContext` debe redactarse como **hechos**, no como órdenes, para no activar las defensas contra inyección. `auto` y `bypassPermissions` no se activan desde la configuración del proyecto.

**Cómo verifica el equipo de Claude Code** *([blog oficial, Addy Osmani](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/))*

- Correr la app de punta a punta "importa más que los tests"; una skill `verify` cerca del código; E2E primero porque es "difícil de engañar"; pruebas de propiedades y diferenciales.
- Tres rondas de arreglo fallidas → una persona. Las reglas de revisión se leen de la rama base: un cambio "no puede modificar" lo que lo juzga. Una aprobación sobre un commit viejo "no significa nada".
- Puertas por commit con modos apagado/observar/forzar; después de dos bloqueos en una sesión, el siguiente commit pasa para no atascar.
- Reglas nuevas solo si el patrón aparece en al menos 2 PR, se detecta en un diff y lo aprueba una persona. Tests inestables: ni saltarlos, ni dormirlos, ni reintentarlos.
- Un revisor afinado es mejor que apilar revisores. Se miden reversiones y rechazos. Se podan las reglas y las suites con regularidad.

**Comunidad**

- "Si una regla la puede comprobar una máquina, no debería ser una línea en AGENTS.md"; "nunca uses AGENTS.md como frontera de seguridad". *(r/ChatGPTCoding)*
- "Una skill que nunca invoqué anuló mi CLAUDE.md": los conflictos entre skills e instrucciones se zanjan probando en modo headless (`claude -p --output-format json`) con un caso de prueba. *(dev.to)*
- Goldman Sachs retira Claude Code de sus operadores; la discusión apunta a agentes corriendo en las máquinas principales con datos sensibles, y a excesos de facturación. "Daría a los agentes credenciales separadas con solo los permisos que necesitan." *(HN, r/ChatGPTCoding)*
- La opción "no volver a preguntar" de Claude Code dejó contraseñas en 1.122 archivos públicos (`.claude/settings.local.json` subido a git). Boris Cherny, del equipo: "históricamente Claude Code no limpia secretos; estamos viendo qué hacer". *(Apiiro, HN)*
- Backdoor en la extensión de Claude Code para VS Code en el marketplace de Cursor: no fue un fallo de Anthropic, sino de ese marketplace. Las extensiones también son cadena de suministro. *(HN)*
- Reintentos de agentes que duplican cobros: claves de idempotencia e identificadores de operación estables. *(dev.to)*
- "Nuestros tests del agente pasaron; CI habría fallado": la compuerta de fusión atrapó lo que el agente no vio. *(dev.to)*
- Las notas de versión generadas desde diffs "alucinan": el changelog sale de commits convencionales + issues enlazados. release-please 7,8K ★. *(dev.to, GitHub)*
- Turborepo 31K ★, Nx 29K ★: el monorepo es opcional y se decide por perfil. *(GitHub)*

## 10. Aislamiento, costos, privacidad y evaluación de skills (sexta ronda)

```text
---
✅ All agents reported back!   (aislamiento y credenciales)
├─ 🟠 Reddit: 3 threads │ 1,240 upvotes │ 196 comments
├─ 🟡 HN: 5 stories │ 75 points │ 81 comments
├─ 👩‍💻 dev.to: 3 articles │ 67 reactions │ 39 comments
├─ 🐙 GitHub: 1 item
├─ 🗣️ Top voices: r/ClaudeCode, r/devops, r/netsec
├─ 🕒 Limited recent data: only 2 of 12 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/isolate-coding-agents-devcontainer-docker-sandbox-vm-credentials-least-privilege-raw-v3.md
---
✅ All agents reported back!   (evaluación de skills)
├─ 🟠 Reddit: 1 thread │ 105 upvotes │ 58 comments
├─ 🟡 HN: 2 stories │ 3 points
├─ 👩‍💻 dev.to: 11 articles │ 48 reactions │ 129 comments
├─ 🐙 GitHub: 1 item │ 27,754 stars │ 1,082 open issues/PRs
├─ 🗣️ Top voices: r/ClaudeCode
├─ 🕒 Limited recent data: only 2 of 15 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/evaluating-skills-and-agent-instructions-evals-headless-claude-p-testing-prompts-raw-v3.md
---
✅ All agents reported back!   (privacidad y licencias)
├─ 🟠 Reddit: 9 threads │ 13 comments
├─ 🟡 HN: 13 stories │ 584 points │ 350 comments
├─ 👩‍💻 dev.to: 12 articles │ 601 reactions │ 457 comments
├─ 🐙 GitHub: 1 item
├─ 🗣️ Top voices: r/opensource
├─ 🕒 Recent evidence is thin: only 16 of 35 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/privacy-by-design-pii-gdpr-small-apps-open-source-license-compliance-scanning-raw-v3.md
---
```

(La corrida de costos y modelos repitió sobre todo historias ya registradas; su archivo crudo está en `~/Documents/Last30Days/`.)

La señal de la comunidad fue **escasa** en aislamiento, evaluación y privacidad. Las conclusiones se apoyan sobre todo en fuentes oficiales:

- **Aislamiento:** el dev container de referencia de Claude Code trae un firewall que niega todo por defecto, y la documentación oficial dice que **solo así** es razonable correr sin preguntas de permisos. Debe usarse un usuario no root (el CLI rechaza el flag como root). Para trabajos sin nadie que responda: `--permission-mode auto --permission-prompts none`. *(code.claude.com: devcontainer, sandbox-environments, headless)*
- **Evaluación de skills:** `claude plugin eval` (v2.1.269+) corre cada caso 3 veces con el plugin y 3 sin él, con *graders* por caso. *(code.claude.com: plugin-evals)* Google Cloud (3-nov-2026) da cinco reglas: revisar primero el enrutamiento (Δ = 0 suele significar que la skill no se activó); evaluar con y sin, varias veces (más de un tercio de las tareas variaron entre corridas idénticas); nunca en la PC del desarrollador; medir por separado correctitud, eficiencia y seguridad para que el agente no haga trampa; y enseñar hábitos en vez de volcar documentación. Al cambiar de modelo, borrar las skills cuyo aporte cae a cero. Menciona **SkillSpector** de NVIDIA para detectar inyección y exfiltración en el texto de las skills.
- **Costos:** un modelo barato que orquesta y le pide ayuda a Opus logró la precisión de Opus a un costo 4 veces menor, según un caso publicado en HN. Otros advierten que la economía de los modelos cambia tan rápido que la mejor combinación depende de la tarea. Varias empresas recortan el acceso a agentes por excesos de facturación. *(HN)*
- **Privacidad:** el EDPB (resumen de feb-2026) recuerda que la protección de datos desde el diseño "es una obligación, no una opción" del RGPD. El ICO pide cifrar los datos almacenados, los backups y lo que viaja por la red, y tener plazos de retención. Las guías para desarrolladores coinciden en logs sin datos personales, seudonimización y auditar los SDK de terceros. *(edpb.europa.eu, ico.org.uk)*
- **Licencias:** `dependency-review-action` acepta `allow-licenses` o `deny-licenses` (identificadores SPDX). GitHub recomienda una lista de bloqueo antes que una de permitidos. *(docs.github.com)* *(superado por §13: `deny-licenses` está obsoleta y en repos privados hace falta GitHub Advanced Security)*

## 11. Prueba práctica de guardias (Claude Code 2.1.332, Windows)

En una carpeta aislada (scratchpad), `claude -p` con Haiku 5.5 y `--permission-mode acceptEdits`:

- Hook `PreToolUse` en Python con `permissionDecision: "deny"`: bloqueó el `.env` en 3 de 4 corridas. En la primera corrida **no** bloqueó y el archivo se creó; no se pudo determinar la causa (el registro de la guardia todavía no existía en esa versión). En las corridas que bloqueó, el agente informó el bloqueo y no buscó otra vía.
- Regla `permissions.deny` (`Edit(./.env)`, `Read(./.env)`) sin hook: bloqueó 2 de 2.
- El mismo script reconoce el formato de Codex (`apply_patch` con las cabeceras `*** Add File:`) en pruebas simuladas; falta la prueba real con Codex.
- `python` resolvía al alias `WindowsApps` de la Microsoft Store: en los hooks hay que usar un intérprete explícito.
- Conclusión: capas (deny nativo + guardia + Gitleaks) y un `flujo doctor` que pruebe la guardia con un canario.

- **Presets probados:** un preset con `strategy: append` sobre `spec-template`, instalado con `specify preset add --dev`, quedó activo en la pila de composición (`specify artifact info spec-template --json`). La plantilla efectiva (`resolve-template.ps1`, 140 líneas) termina con la sección agregada. También existen `prepend`, `wrap` y `replace-section` (con `selector`).
- **Bundles:** según la documentación, un bundle local "aporta el manifiesto, no un repositorio de componentes": sus piezas tienen que resolverse desde catálogos o desde instalaciones existentes. `bundle build` produce un ZIP reproducible con el manifiesto, el README y los assets locales.
- **Extensiones probadas:** `extension.yml` con el comando `speckit.flujo.revisar-spec` y un hook `after_tasks`, instalada con `specify extension add --dev`, se registró solo en la integración activa (Claude: `.claude/skills/speckit-flujo-revisar-spec`). `specify integration use codex` la registró también en `.agents/skills/`, y Claude la conservó.

## 12. Codex en la práctica y problemas de Spec Kit (séptima ronda)

```text
---
✅ All agents reported back!   (Codex CLI)
├─ 🟠 Reddit: 3 threads │ 149 upvotes │ 264 comments
├─ 🟡 HN: 20 stories │ 1,341 points │ 619 comments
├─ 👩‍💻 dev.to: 9 articles │ 14 reactions │ 1 comments
├─ 🐙 GitHub: 1 item │ 136,674 stars │ 28,828 open issues/PRs
├─ 🗣️ Top voices: r/ChatGPTCoding, r/codex
├─ 🕒 Recent evidence is thin: only 5 of 33 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/codex-cli-best-practices-workflow-tips-agents-md-reviews-raw-v3.md
---
✅ All agents reported back!   (Spec Kit en la práctica)
├─ 🟠 Reddit: 4 threads │ 54 upvotes │ 92 comments
├─ 🟡 HN: 2 stories │ 34 points │ 26 comments
├─ 👩‍💻 dev.to: 13 articles │ 8 reactions │ 3 comments
├─ 🐙 GitHub: 1 item │ 152,156 stars │ 255 open issues/PRs
├─ 🗣️ Top voices: r/GithubCopilot, r/ChatGPTCoding
├─ 🕒 Recent evidence is thin: only 8 of 20 dated items are from the last 7 days.
└─ 📎 Raw results saved to ~/Documents/Last30Days/spec-kit-real-world-problems-pitfalls-experience-raw-v3.md
---
```

- "Codex solo vale la pena para mí en tareas de menos de 30 minutos; lo que es más largo se vuelve cuidarlo." *([r/ChatGPTCoding](https://www.reddit.com/r/ChatGPTCoding/comments/1xnlgqm/four_days_with_codex_and_i_genuinely_cant_believe/))* → Codex como revisor y para tareas paralelas cortas.
- Varios usuarios reportan que OpenAI volvió a activar en silencio el entrenamiento con sus chats de Codex, aunque lo habían desactivado. *(HN)* → revisar los controles de datos con regularidad.
- Los límites de uso de ChatGPT y Codex se unifican. *(centro de ayuda de OpenAI, vía HN)*
- Sobre los problemas de Spec Kit en proyectos reales, la evidencia del mes fue escasa. La pregunta de fondo sigue siendo la sobrecarga en cambios pequeños, y por eso se agregó el **carril rápido** en FLUJO.md. Hay marcos para **puntuar la calidad de una spec** antes de usarla (Medium), que coinciden con nuestros pasos de checklist y analyze.

## 13. Primera revisión independiente: Codex (2026-11-28)

Revisor: Codex CLI 0.172.0, `gpt-6.2-astra`, esfuerzo `high`, con `codex exec -s read-only`. Informe completo en [revision/2026-11-28-informe-codex.md](../revision/2026-11-28-informe-codex.md). Resultado: **3 críticos, 13 importantes y 2 menores**; aprobaba solo un piloto limitado al perfil CLI.

Hechos observados en la práctica durante la revisión (prueba local):

- Orca lanzó el worker de Codex en **"YOLO mode"** por su configuración de permisos de agentes. El encargo nunca se envió: se detuvo el worker.
- `codex exec -s read-only` en Windows **rechazó todos los comandos de shell** ("blocked by policy"), incluso `Get-Content` y `git status`. La primera corrida no pudo leer el repo; en la segunda, los documentos se pasaron dentro del encargo.
- El catálogo de modelos de la cuenta (`~/.codex/models_cache.json`) ya no coincide con el mapa de wshobson/agents.

Hechos verificados por el revisor en documentación primaria (documentación de versión):

- `read-only` es el valor por defecto de `codex exec`, no de Codex en general.
- `permissionDecision: "ask"` en `PreToolUse` no funciona en Codex: se registra como fallo y la llamada continúa.
- Los hooks nuevos o modificados de Codex requieren confiar en su definición en `/hooks`.
- El límite de unos 8.000 caracteres de las skills de Codex es del catálogo inicial, no de cada cuerpo.
- Los subagentes de Codex heredan `sandbox_mode` y `approval_policy` de la sesión padre (código de `role.rs` en 0.172.0).
- El sandbox de shell de Claude Code no aísla en Windows nativo (solo macOS, Linux y WSL2).
- `dependency-review-action` necesita GitHub Advanced Security en repos privados; `deny-licenses` está obsoleta.

Todas las correcciones se aplicaron a FLUJO (v3), DISENO-KIT (v2), ARQUITECTURAS, ORCA, HERRAMIENTAS y PREPARACION.

### 13.1 Segunda revisión: Claude Opus 5.5 max, otra cuenta (2026-11-28)

Revisor: Claude Opus 5.5, esfuerzo `max`, en una cuenta distinta a la del autor, con escritura bloqueada. Informe en [revision/2026-11-28-informe-ronda2-claude.md](../revision/2026-11-28-informe-ronda2-claude.md). Veredicto: **NO LISTO** (2 críticos, 7 importantes, 2 menores), con bloqueantes acotados. Confirmó como correctos los 18 hallazgos de Codex: v2 resolvía 8 y dejaba 10 a medias.

Hechos nuevos que aportó, con su fuente:

- Con la v2, tu sesión de `gh` y tu credencial del Git Credential Manager quedaban al alcance de los agentes, y como el PR lo abre el bot, podían aprobarlo y fusionarlo (razonamiento sobre el diseño).
- En repos **privados con GitHub Free**, las revisiones obligatorias, las ramas protegidas y CODEOWNERS no se hacen cumplir (planes de GitHub, documentación).
- "Require review from Code Owners" solo obliga en los archivos que tienen dueño (reglas de los rulesets, documentación).
- Claude Code en Windows tiene una herramienta `PowerShell` aparte; el matcher `Bash|PowerShell` la cubre. Un hook que no arranca es un error no bloqueante, salvo con `"onFailure": "block"` (v2.1.295+) (referencia de hooks, documentación).
- La entrada de los hooks trae `permission_mode`, y el `deny` de un hook se aplica incluso en `bypassPermissions` (permisos del Agent SDK, documentación).
- Las puertas de Orca se pueden cerrar con `gate-resolve` (skill de orquestación de Orca, réplica pública; a confirmar con `orca skills get orchestration`).
- OSV-Scanner v1 no lee `uv.lock`; la v2 sí (documentación de OSV).
- `claude --bare` omite hooks, skills, MCP y `CLAUDE.md` (referencia de la CLI).

Todas las correcciones se aplicaron en la v3 del diseño y en [PILOTO.md](../PILOTO.md).

### 13.2 Tercera revisión: Codex (2026-11-28)

Informe en [revision/2026-11-28-informe-ronda3-codex.md](../revision/2026-11-28-informe-ronda3-codex.md). Veredicto: **NO LISTO**, con dos bloqueantes: separar la sesión humana (incluido el navegador) del entorno que ejecuta código, y una identidad de bot que GitHub soporte. N4, N5, N6, N10 y N11 de la ronda 2 quedaron resueltos.

Hechos nuevos, con su fuente:

- Los tokens personales finos tienen como limitación contribuir a repos donde el titular es solo colaborador (documentación de tokens de GitHub).
- GitHub anula aprobaciones cuando cambia el **diff**, no con cualquier commit (reglas de los rulesets).
- La API de reglas de rama no devuelve CODEOWNERS ni acredita el bypass vacío, y puede ocultar `bypass_actors` (API de rulesets).
- Por defecto, WSL2 monta los discos de Windows y permite lanzar procesos de Windows (`wsl.conf`, Microsoft).
- `uv run` puede sincronizar dependencias antes de ejecutar; `uv lock --check` comprueba que el lockfile coincide (documentación de uv).
- Codex 0.172.0 se niega a arrancar fuera de un repo git sin `--skip-git-repo-check` (código de `exec/src/lib.rs`).
- `claude --bare` no lee el OAuth ni el llavero (documentación de modo headless).
- `SessionStart` no puede bloquear; solo aporta contexto (referencia de hooks).
- Orca v1.4.281 documenta **Settings → Agents → Agent Permissions → Manual** y respeta argumentos personalizados por agente (documentación de Orca).

Correcciones aplicadas en la v4 del diseño y en [PILOTO.md](../PILOTO.md).

### 13.3 Cuarta revisión, juicio final: Claude Opus 5.5 max, otra cuenta (2026-11-29)

Informe en [revision/2026-11-29-informe-ronda4-claude.md](../revision/2026-11-29-informe-ronda4-claude.md). Veredicto: **LISTO CON CAMBIOS MENORES, sin bloqueantes.** Los dos bloqueantes de la ronda 3 quedaron resueltos en lo esencial. Los cinco cambios menores se aplicaron y lo que queda va a la spec del kit ([PREPARACION §3.1](../PREPARACION.md)).

Hechos verificados, con su fuente:

- Las reglas de varios rulesets **se suman** y se aplica la más restrictiva; un actor con bypass en un ruleset sigue sujeto a otro sin bypass. En un repo personal, el bypass se da al rol *Repository admin* (documentación y blog de GitHub).
- Cualquiera con permiso de push puede crear una release, y una release inmutable solo congela lo ya publicado (API de releases, documentación de releases inmutables).
- Para fijar la app de origen de un check obligatorio, esa app tiene que haber enviado un check hace poco; un check obligatorio omitido queda "Pending" (reglas y diagnóstico de checks).
- Un `disableAllHooks` de proyecto o local, o un `--settings`, apaga los hooks de usuario; la configuración gestionada no se puede anular (hooks y managed settings de Claude Code).
- Los agentes manejan el navegador integrado de Orca y heredan su perfil activo (documentación de perfiles de Orca).
- `git commit` con pre-commit instalado ejecuta los hooks, incluidos los `repo: local` con cualquier comando (pre-commit).
- Las reglas `PowerShell(...)` tienen la misma forma que las de Bash y se evalúan por comando (permisos de Claude Code).
- `gh attestation verify` necesita `--signer-workflow` para validar qué workflow firmó (manual de `gh`).

## 14. Cómo leer la evidencia de este documento

Cada conclusión pesa según su origen. Desde la revisión de Codex se distinguen cuatro tipos:

| Tipo | Ejemplos en este documento | Cómo se usa |
|---|---|---|
| **Prueba local** | Canario de guardias (§11), presets y extensiones (§8, §12), YOLO y sandbox de Codex (§13) | Hecho comprobado en esta PC, con su versión |
| **Documentación de versión** | Spec Kit v1.4.4, Claude Code, Codex 0.172.0 | Vale para esa versión; se vuelve a comprobar al actualizar |
| **Estudio acotado** | TDD multiagente (+15,5 a 23,7 puntos, **20 apps web**, depende del modelo), "Architecture Without Architects" | Indica una dirección; no se extrapola fuera de su ámbito |
| **Experiencia comunitaria** | 62 % más caro con equipos de subagentes, Codex rinde en tareas de menos de 30 min, 30 ingenieros para microservicios, imágenes 3-5 veces más caras | **Hipótesis para el piloto**, que se confirman o descartan con las mediciones del kit |

Corrección de OWASP: en la lista de aplicaciones LLM, *Excessive Agency* es `LLM06:2025`. La lista de **aplicaciones agénticas 2026** es otra publicación distinta; no se mezclan sus códigos.

## 15. Huecos conocidos

- ESLint o Biome para TypeScript: no hubo evidencia reciente suficiente; se decide con un ADR.
- El mecanismo exacto para instalar el workflow `flujo` en lugar del estándar de Spec Kit: no se ha probado todavía.
- Cómo leer desde `flujo doctor` el modo de permisos de Orca (la opción está en Settings → Agents → Agent Permissions) y los argumentos efectivos de un despacho.
- Si un ruleset con bypass "solo pull requests" para el dueño deja intacto el ruleset de revisión (se valida en el paso 0).
- Reddit llega solo por Arctic Shift desde esta red: la cobertura de Reddit puede ser parcial.
