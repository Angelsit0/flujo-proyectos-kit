# flujo-proyectos-kit

Kit para crear proyectos de producción con agentes de IA (Claude Code + Codex, orquestados en Orca): spec primero, TDD estricto, revisión cruzada entre modelos y controles de seguridad automáticos.

**Estado:** diseño **cerrado para construir el piloto** (2026-11-29), tras cuatro rondas de revisión independiente (Codex y Claude Opus max en otra cuenta). Veredicto final: listo con cambios menores, ya aplicados. Todavía no hay código del kit: primero se cierran las decisiones de [docs/PREPARACION.md](docs/PREPARACION.md) y se construye un **piloto mínimo** (perfil CLI).

| Documento | Qué tiene |
|---|---|
| [docs/ESTADO.md](docs/ESTADO.md) | **Para retomar:** qué se hizo, dónde quedó y qué sigue |
| [docs/PILOTO.md](docs/PILOTO.md) | **Empieza aquí:** la guía de una página del piloto (v0.1) |
| [docs/FLUJO.md](docs/FLUJO.md) | El flujo completo, de la idea a producción, explicado paso a paso |
| [docs/DISENO-KIT.md](docs/DISENO-KIT.md) | El plano del kit: piezas, estructura generada, guardias, agentes, skills, configuración y plan de construcción |
| [docs/ARQUITECTURAS.md](docs/ARQUITECTURAS.md) | Arquitectura y stack por defecto según el tipo de proyecto, más los principios comunes |
| [docs/HERRAMIENTAS.md](docs/HERRAMIENTAS.md) | Qué herramientas, skills y agentes usamos, con veredicto y motivo |
| [docs/ORCA.md](docs/ORCA.md) | Cómo se orquesta en Orca: papeles, cuentas, modelos, puertas, automatizaciones |
| [docs/PREPARACION.md](docs/PREPARACION.md) | Decisiones pendientes y qué falta antes de implementar |
| [docs/investigacion/](docs/investigacion/2026-11-27-hallazgos.md) | Evidencia y fuentes de la investigación |
| [docs/revision/](docs/revision/ENCARGO-REVISION.md) | Encargo de revisión independiente e informes de los revisores |
