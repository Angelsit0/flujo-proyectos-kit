# Flujo de proyectos: de la idea a producción

Guía del **flujo-proyectos-kit**. Explica qué pasos seguir, qué hace cada herramienta, quién (qué modelo) hace cada trabajo, y qué tienes que saber para que lo que construyas sea funcional, seguro, escalable y mantenible en producción.

> Estado: propuesta v3 (2026-11-28), corregida con la [revisión de Codex](revision/2026-11-28-informe-codex.md). Basada en investigación con documentación oficial (Context7), comunidad (last30days) y web. Ver [Fuentes](#fuentes).
>
> **¿Vas a empezar?** El piloto (v0.1) usa solo una parte de este flujo: sigue [PILOTO.md](PILOTO.md). Este documento describe el diseño completo.
>
> Documentos hermanos: [HERRAMIENTAS.md](HERRAMIENTAS.md) (qué usamos y por qué) · [ORCA.md](ORCA.md) (cómo se orquesta) · [ARQUITECTURAS.md](ARQUITECTURAS.md) (qué arquitectura según el tipo de proyecto) · [investigacion/](investigacion/2026-11-27-hallazgos.md) (evidencia).

---

## 1. La idea en una frase

**Ninguna funcionalidad se programa sin una spec aprobada, ningún comportamiento se implementa sin un test que falle primero, y nada llega a producción sin que lo revise un modelo distinto al que lo escribió y sin pasar los controles automáticos.** (Los cambios pequeños sin funcionalidad nueva van por el [carril rápido](#fase-5-ciclo-por-funcionalidad-se-repite), con sus propias garantías.)

Tres principios sostienen todo el flujo:

1. **Spec como fuente de verdad (SDD).** La spec dice *qué* construir y *por qué*. Si la spec y el código no coinciden, se corrige uno de los dos a propósito, nunca por accidente.
2. **TDD como definición de "terminado".** El test dice *cuándo* está hecho. Un estudio de 2026 midió entre 15,5 y 23,7 puntos más de precisión con TDD multiagente en **20 apps web**, con modelos capaces (el resultado depende del modelo y del método); el TDD incremental (tarea a tarea) es el que da más control.
3. **Las reglas se hacen cumplir, no se piden.** La comunidad lo repite: un agente metido en una tarea se salta AGENTS.md. Por eso las reglas críticas viven en **hooks, permisos y CI**, no solo en texto.

---

## 2. El mapa completo

```mermaid
flowchart TD
    A[0. Preparación de la máquina<br/>una sola vez] --> B[1. Brief<br/>tú + grill-me]
    B --> B2[1.5 Buscar antes de construir<br/>open source, plataformas existentes]
    B2 --> C[2. Investigación y arquitectura<br/>stack, ADRs, modelo de amenazas]
    C --> D[3. Constitución del proyecto<br/>reglas no negociables]
    D --> E{¿Tiene interfaz?}
    E -- sí --> F[4. Diseño UI<br/>Codex genera mockups, tú eliges]
    E -- no --> G
    F --> G[5. Ciclo por funcionalidad]
    subgraph G [5. Ciclo por funcionalidad]
        G1[specify + clarify<br/>Opus 5.5 high] --> G2[checklist + plan + tasks + analyze]
        G2 --> G3[Revisión cruzada de spec<br/>un revisor de la otra familia]
        G3 --> P1{{PUERTA 1<br/>tú apruebas el PR de la spec}}
        P1 --> G4[Implementación TDD<br/>rojo → verde → refactor, en worktree]
        G4 --> G5[converge + ejecutor + revisión final<br/>un revisor de la otra familia]
        G5 --> G6[PR del bot + CI completo]
        G6 --> P2{{PUERTA 2<br/>tú apruebas y fusionas en GitHub}}
    end
    G --> H[6. Release y producción<br/>staging, deploy, observabilidad, rollback]
    H --> I[7. Aprendizaje<br/>registro → nuevas skills, reglas]
    I -.siguiente funcionalidad.-> G
```

Hay **dos puertas humanas obligatorias**: aprobar la spec (antes de escribir código) y aprobar y fusionar el PR (antes de producción). Las dos son **PR en GitHub** que solo tú puedes aprobar; Orca te avisa, pero el candado lo pone GitHub ([DISENO-KIT §8.3](DISENO-KIT.md#83-las-puertas-de-punta-a-punta)). Todo lo demás lo hacen los agentes.

---

## 3. Quién hace qué: el equipo de agentes

Cada trabajo tiene un agente con su modelo y su nivel de esfuerzo. La regla es **modelo caro donde un error cuesta caro** (spec, revisión, seguridad) y **modelo eficiente donde hay mucho volumen** (implementar, buscar).

| Rol | Herramienta / modelo | Qué hace | Por qué este modelo |
|---|---|---|---|
| **Arquitecto / especificador** | Claude Opus 5.5, esfuerzo high | Brief, spec, plan, ADRs | La spec es lo más caro de equivocar |
| **Investigador** | Claude Haiku 5.5 o Sonnet 5.5 + Context7 + last30days | Docs actuales, comparar librerías, estado del arte | Mucho volumen de lectura, poco razonamiento |
| **Revisor de spec** | **Codex** `gpt-6.2-astra` high, en sesión de solo lectura lanzada por el kit ([DISENO-KIT §7.4](DISENO-KIT.md#74-perfiles-de-permisos-por-papel-los-impone-el-lanzador)). Si Codex no está disponible, la garantía "otra familia" queda **pendiente y visible**: tú decides si aceptas a Claude con contexto limpio | Busca huecos, ambigüedades, riesgos | La otra familia ve lo que el autor no ve; **un** revisor afinado vale más que varios apilados |
| **Escritor de tests** | Claude Sonnet 5.5 | Escribe tests que fallan (fase roja) | Separado del implementador a propósito |
| **Implementador** | Claude Sonnet 5.5 (Opus para lo complejo) **o Codex** en otro worktree | Hace pasar los tests (fase verde) y refactoriza | Volumen alto; Codex da cuota extra |
| **Revisor de código** | **La otra familia** del que implementó: Codex `gpt-6.2-astra` si escribió Claude, Claude Opus 5.5 high si escribió Codex, siempre lanzado por `flujo revisar` | Correctitud, diseño, mantenibilidad | Sin sesgo de autoaprobación; se mide y se afina con `## Code Review Rules` |
| **Revisor de seguridad** | Semgrep, Gitleaks, OSV/Trivy (deciden) + **el mismo revisor principal** con un encargo de seguridad (autorización, secretos, inyección) | Vulnerabilidades, secretos, inyección | Es otra dimensión del mismo revisor, no un segundo revisor; manda lo determinista |
| **Diseñador visual** | **Codex** `gpt-6.1-terra` + `$imagegen` | Mockups, wireframes, iconos, ilustraciones; revisar capturas contra el diseño | Claude no genera imágenes; Codex sí. Terra interpreta pantallas, `$imagegen` dibuja |
| **Rescatador** | **Codex** `gpt-6.2-astra` xhigh (o `/codex:rescue`) | Bugs en los que Claude se atasca | Primero diagnostica **en solo lectura**; si tiene que corregir, pasa a un worktree propio y **Claude revisa su arreglo** |

**Por qué separar al escritor de tests del implementador:** si el mismo agente escribe el test y el código, tiende a ajustar el test para que pase. En el kit son **dos sesiones distintas**, y el ejecutor lo comprueba en el historial: el commit `test:` tiene que fallar por la aserción esperada, y el commit `feat:` siguiente **no puede tocar tests** ([DISENO-KIT §4.1](DISENO-KIT.md#41-la-máquina-de-estados-del-ciclo)). Si un test está mal, se vuelve a la fase roja a propósito.

### Cómo repartir tus cuentas

Tienes **dos cuentas de Claude** (ya separadas con `CLAUDE_CONFIG_DIR`: `~/.claude` y `~/.claude-angel`) y **una de Codex**. Eso son tres cuotas independientes:

| Cuenta | Uso principal | Uso secundario |
|---|---|---|
| **Claude A** (principal) | Orquestar: brief, spec, plan, revisiones con Opus | Puertas humanas contigo |
| **Claude B** | Implementar en un worktree aparte (TDD) | Relevo cuando A llega al límite |
| **Codex** | Revisor cruzado (local y en GitHub) + imágenes de UI | Implementar tareas paralelas `[P]` en su propio worktree; rescates |

Regla de oro: **nunca dos agentes editando la misma carpeta**. Cada sesión que escribe código trabaja en su propio *git worktree*. El revisor trabaja en solo lectura, y eso **lo impone el lanzador** del kit, no una instrucción: Orca puede estar configurado en "YOLO" y abrir a Codex sin sandbox (pasó en la práctica, ver [DISENO-KIT §4.0](DISENO-KIT.md#40-lo-que-mostró-la-prueba-práctica-claude-code-21332-windows-2026-11-27)).

**Todo esto se maneja desde Orca:** el coordinador (Claude A) lanza los escritores con `orca orchestration worker-start --agent claude --model … --effort …` en worktrees hijos, y los revisores con `flujo revisar`. Orca te avisa con sus *decision gates*, pero las puertas que de verdad bloquean son los PR en GitHub. Paso a paso en [ORCA.md](ORCA.md).

**Cuidado con paralelizar de más:** en una prueba de la comunidad, un agente con skills dio la misma calidad que un equipo de subagentes, y el equipo costó un 62 % más. Se paraleliza solo lo independiente (tareas `[P]`), con 3 o 4 workers como máximo a la vez, según la memoria de la máquina.

Nota sobre imágenes: según reportes de la comunidad, generar imágenes en Codex consume la cuota de 3 a 5 veces más rápido que el texto. Úsalo para pantallas clave y variantes de diseño, no para cada detalle.

---

## 4. Las fases, paso a paso

### Fase 0: Preparación de la máquina (una sola vez)

| Qué | Para qué |
|---|---|
| `uv` + `specify-cli` fijado en **v1.4.4** | El motor de Spec Kit (fijar versión = reproducible) |
| Codex CLI con sesión iniciada (`codex login`) | Revisor, imágenes, implementador paralelo |
| (Después del piloto) Plugin oficial `openai/codex-plugin-cc` en Claude Code | Usar Codex desde Claude: `/codex:review`, `/codex:adversarial-review`, `/codex:rescue`. En el piloto, la revisión va solo por `flujo revisar` |
| Context7 MCP (ya instalado) | Documentación actual de cualquier librería |
| `gh` con la identidad **del bot** (GitHub App), no la tuya | Abrir PR y ver CI. Tu cuenta no puede estar en la máquina de los agentes: si estuviera, un agente podría aprobar y fusionar a tu nombre. Tú apruebas y fusionas **desde el celular** (GitHub Mobile), nunca desde un navegador de la PC de los agentes ([DISENO-KIT §7.4](DISENO-KIT.md#74-perfiles-de-permisos-por-papel-los-impone-el-lanzador)) |
| `gitleaks`, `semgrep` (vía pre-commit) | Bloquear secretos y patrones inseguros antes del commit |
| Cuentas en Orca | `orca account add --agent claude` (segunda cuenta) y `orca account add --agent codex` |
| (Opcional) Obsidian + `obsidian-skills` | Leer y enlazar el cerebro y las decisiones como una bóveda |
| Skills externas revisadas y fijadas | Piloto: grill-me. Después: before-you-build y los agentes elegidos de wshobson/agents (ver [HERRAMIENTAS.md](HERRAMIENTAS.md)) |

El kit trae un comando `flujo doctor` que verifica todo esto y te dice qué falta.

### Fase 1: Brief (tú + Claude como entrevistador)

**Qué haces tú:** contestar preguntas. Claude (Opus) usa la skill **grill-me** de Matt Pocock (la más instalada de 2026): te interroga **una decisión a la vez** hasta que el plan no tenga huecos. Quedan claros:

- **Problema** que resuelve y **para quién**.
- **Qué NO es** (fuera de alcance): esto evita que el proyecto crezca sin control.
- **Criterios de éxito** medibles ("un usuario registra una venta en menos de 30 segundos").
- **Restricciones:** presupuesto, plazos, dónde se despliega, datos sensibles (personales, pagos, salud).
- **Clasificación de datos:** qué datos maneja (públicos, internos, personales, sensibles) y en qué jurisdicción. Desde aquí, spikes, pruebas, mockups y evidencias usan **datos sintéticos o anonimizados**.
- **Quién puede hacer qué:** roles, organizaciones o clientes que no deben ver los datos de otros.
- **Escala esperada:** ¿10 usuarios o 100.000? Esto decide la arquitectura.
- **Recuperación:** cuántos datos se pueden perder como máximo (RPO) y cuánto puede estar caído (RTO). "Nada" y "nunca" no son respuestas: tienen costo.

**Salida:** `docs/brief.md`. Lo apruebas antes de seguir.

Opcional: la skill **before-you-build** hace un pre-mortem del producto ("¿qué haría que esto fracase?") antes de gastar tiempo programando.

### Fase 1.5: Buscar antes de construir

**La pregunta:** ¿ya existe algo open source que haga el 70 % o más de lo que necesitamos? Construir todo desde cero es lo más caro: hay que mantenerlo, asegurarlo y documentarlo para siempre.

**Qué pasa:**

1. **Lista de capacidades:** del brief salen las capacidades necesarias ("autenticación con roles", "catálogo multiidioma", "pagos", "reportes"…).
2. **Búsqueda amplia** (la hace el investigador, Haiku):
   - **GitHub:** `gh search repos` por tema y lenguaje, ordenado por estrellas y actividad.
   - **Directorios:** awesome-selfhosted, openalternative.co y, para ERP, los módulos de **OCA**.
   - **last30days**, para saber qué dice la comunidad **este mes** de cada candidato (problemas reales, no marketing).
   - **Context7**, para ver la calidad de su documentación.
3. **Lista corta** de 3 a 5 candidatos, incluida siempre la opción "construir a medida".
4. **Evaluación con puntaje** (abajo).
5. **Spike con fecha límite** (1 a 5 días) del mejor candidato **con datos sintéticos representativos** (mismo volumen y forma que los reales). Usar datos reales es una excepción registrada ([DISENO-KIT §8.2](DISENO-KIT.md#82-privacidad-y-licencias)).
6. **ADR** con la decisión: *adoptar como plataforma*, *usar como librería*, *construir*, o *híbrido*.

**Tabla de evaluación** (0 a 3 por criterio; los marcados con ⛔ son eliminatorios si sacan 0):

| Criterio | Qué se mira |
|---|---|
| ⛔ **Cobertura** | % de las capacidades que cubre sin modificar su núcleo |
| ⛔ **Licencia** | Se evalúa **según el uso**: interno, SaaS, distribución, modificación. MIT, Apache y BSD casi nunca dan problema. LGPL tiene condiciones al distribuir o modificar la biblioteca. AGPL obliga a ofrecer el código a quien usa por red **una versión modificada**. "Open core" con lo importante en la versión de pago es una trampa |
| ⛔ **Seguridad** | Historial de fallos, cómo avisa los parches (algunas plataformas "open core" solo avisan a los clientes de pago), OpenSSF Scorecard |
| **Mantenimiento** | Último release, mantenedores activos, *bus factor* (cuántas personas lo sostienen) |
| **Extensibilidad** | API, sistema de módulos o plugins, sin necesidad de bifurcar |
| **Salida** | ¿Puedes exportar tus datos e irte? |
| **Costo total** | Servidor, RAM, horas de aprendizaje, actualizaciones |
| **Amigable con IA** | Stack popular, buena documentación (Context7), pruebas automatizables |
| **Requisitos del dominio** | Idiomas, monedas, normas locales y reglas de negocio del brief |

**Reglas para adoptar algo:**

- **Se extiende por su mecanismo oficial** (módulo, plugin, API). **Nunca se modifica el núcleo** ni se bifurca: eso rompe las actualizaciones.
- **Se fija la versión** y se automatiza la vigilancia de parches de seguridad (automatización en Orca).
- Los módulos propios siguen el mismo flujo: spec, TDD y revisión.

### Fase 2: Investigación y arquitectura

**Qué pasa:** el investigador consulta documentación actual (Context7) y lo que la comunidad usa este mes (last30days), y el arquitecto propone.

**Salidas:**

- **ADRs** (`docs/adr/0001-stack.md`, …): una decisión por archivo, con contexto, opciones consideradas, decisión y consecuencias. Así, dentro de 6 meses sabes *por qué* elegiste algo.
- **Requisitos no funcionales:** rendimiento, disponibilidad, seguridad, privacidad, accesibilidad, costos.
- **Modelo de amenazas ligero** (`docs/seguridad/amenazas.md`): una pasada STRIDE por componente, marcando como *frontera de confianza* todo lugar donde entra texto no confiable (formularios, archivos subidos, APIs externas, y contenido que lee un agente de IA).
- **Modelo de autorización** (`docs/seguridad/autorizacion.md`): por cada recurso protegido, **quién** (sujeto) puede hacer **qué** (acción) sobre **cuál** (recurso) y **en qué ámbito** (su organización, sus propios datos). Tener sesión iniciada no da permiso sobre los objetos de otro. De aquí salen los tests negativos de la Fase 5.

**Punto de partida:** [ARQUITECTURAS.md](ARQUITECTURAS.md) trae la arquitectura y el stack por defecto de cada tipo de proyecto (web, API, escritorio, móvil, CLI, datos), con los principios comunes: monolito modular, dominio en el centro, contratos primero y límites entre módulos **comprobados en CI**. Esto último importa porque, si nadie decide la arquitectura, la decide el agente sin que nadie lo revise.

**Qué tienes que saber:** el stack se elige por requisitos, no por moda. Preguntas clave: ¿lo conoce bien la IA? (los stacks populares y estables dan mejores resultados), ¿tiene buen soporte de tests?, ¿se puede desplegar barato donde lo necesitas?

### Fase 3: Constitución del proyecto

`/speckit-constitution` con el preset del kit. Son las reglas que **ningún** agente puede romper:

1. **TDD no negociable:** ningún código de producción sin un test que falle primero (artículo III de Spec Kit).
2. **Seguridad por defecto:** secretos solo en variables de entorno / gestor de secretos; validar toda entrada; consultas parametrizadas; cabeceras de seguridad; dependencias verificadas.
3. **Observabilidad:** logs estructurados, health check, errores rastreables.
4. **Accesibilidad:** WCAG 2.2 AA en interfaces.
5. **Simplicidad:** la solución más simple que cumple la spec; nada "por si acaso".
6. **Commits convencionales y versionado semántico.**
7. **Definición de terminado** (ver sección 6).

### Fase 4: Diseño UI (si hay interfaz)

1. Desde las historias de usuario, **Codex `$imagegen`** genera 2 o 3 variantes de cada pantalla clave (primero wireframe gris, luego alta fidelidad), **incluidos los estados de error, carga y vacío**, no solo la pantalla ideal.
2. **Tú eliges** una dirección.
3. Se extraen los **design tokens** (colores, tipografía, espaciado, radios) a `docs/diseno/tokens.json` en formato estándar DTCG.
4. Se lista el inventario de componentes.
5. Durante la implementación, el agente toma capturas con Playwright y las compara con el mockup, y **axe** audita la accesibilidad. Si la auditoría falla, no se avanza.
6. **axe no basta para WCAG** (el W3C exige evaluación humana). En los recorridos críticos se prueba además: solo con teclado, orden del foco, zoom al 200 %, y un lector de pantalla (NVDA en Windows) que anuncie errores y cambios.
7. **Idiomas:** si el proyecto es multilingüe, se prueba con un idioma de textos largos o con pseudolocalización, formatos de fecha y dinero y, si aplica, escritura de derecha a izquierda.

Los mockups son **referencia**, no código: la interfaz real se construye con componentes y tokens, no copiando una imagen.

### Fase 5: Ciclo por funcionalidad (se repite)

Cada funcionalidad es un ciclo completo y pequeño. **Pequeño es la clave**: la comunidad coincide en que cuanto más grande es la tarea que le das a la IA, más espectacular es el fallo.

| Paso | Comando | Quién | Salida |
|---|---|---|---|
| 1. Especificar | `/speckit-specify` | Opus high | `specs/NNN-x/spec.md`: historias, criterios de aceptación |
| 2. Aclarar | `/speckit-clarify` | Opus high, te pregunta | Ambigüedades resueltas en la spec |
| 3. Checklist | `/speckit-checklist` | Opus | Calidad de requisitos + seguridad |
| 4. Planificar | `/speckit-plan` | Opus + investigador | `plan.md`, contratos, modelo de datos |
| 5. Tareas | `/speckit-tasks` | Opus | `tasks.md`: cada tarea con su test primero; `[P]` = paralelizable |
| 6. Analizar | `/speckit-analyze` | Opus | Consistencia spec ↔ plan ↔ tareas |
| 7. Revisión cruzada | `revisar-spec` (`/speckit-flujo-revisar-spec`) | **Un** revisor de la otra familia, lanzado por `flujo revisar` | Informe de hallazgos; se corrigen |
| **PUERTA 1** | PR de la spec | **Tú** | Apruebas y fusionas el PR con spec, plan y contratos |
| 8. Implementar | `/speckit-implement` (TDD) | Escritor de tests → implementador, en worktree | Código + tests, commits pequeños |
| 9. Converger | `/speckit-converge` | Opus | ¿Lo hecho cumple la spec? Lo que falta se anota como tareas |
| 10. Verificar y revisar | `flujo verificar` (ejecutor) + `revisar-final` (`/speckit-flujo-revisar-final`) | La app corre de punta a punta; **un** revisor principal de la otra familia (Codex si escribió Claude) + revisión de seguridad aparte | Evidencia guardada; hallazgos corregidos |
| 11. Pruebas de mutación | (en módulos críticos) | Automático | Confirma que los tests de verdad detectan errores |
| 12. PR + CI | `gh pr create` con la GitHub App | CI | Todo en verde |
| **PUERTA 2** | GitHub | **Tú** | Apruebas y fusionas desde el celular u otro usuario |

**Carril rápido para cambios pequeños.** No todo necesita el ciclo completo: un error puntual, un texto o una dependencia que actualizar no llevan spec, plan ni tareas. Para que el flujo no se vuelva burocracia, hay un carril corto con las mismas garantías esenciales:

1. **Evidencia del problema** según el tipo de cambio (tabla de abajo); para un error de comportamiento, un test que lo reproduce (rojo).
2. **Arreglo mínimo** (verde) y refactor si hace falta.
3. Skill `verificar` + **revisión de la otra familia** + CI completo.
4. **Puerta 2** (tu aprobación del merge).

Se usa el carril rápido solo si el cambio **no** agrega funcionalidad, **no** toca datos personales, **no** cambia un contrato de API y **no** requiere una decisión de arquitectura. Además, **nunca** van por el carril rápido los cambios en: permisos o autorización, autenticación, CI o despliegue, guardias o archivos de contexto, migraciones de datos y dependencias de seguridad (auth, criptografía). Si cumple alguna de esas condiciones, va por el ciclo completo. El comando `flujo rapido` (de la CLI) detecta por las rutas y el tipo de cambio lo que puede, y **pregunta** lo que no puede deducir del diff (por ejemplo, el impacto de una actualización).

**La evidencia depende del tipo de cambio:**

| Cambio | Evidencia |
|---|---|
| Error de comportamiento | Test rojo reproducible que después pasa |
| Texto o contenido | Captura o salida antes y después |
| Configuración | Prueba de arranque con la configuración nueva |
| Actualización de dependencia | Notas de la versión revisadas + CI completo + `verificar` |
| Retirar un test inestable | Si era la única prueba de un criterio, primero una prueba que lo sustituya |

**El ciclo TDD dentro del paso 8, por cada tarea:**

1. **Rojo:** el escritor de tests escribe el test. Se ejecuta y **debe fallar** (si pasa sin código nuevo, el test no prueba nada).
2. **Verde:** el implementador (otra sesión) escribe el mínimo código para que pase, sin tocar los tests. El ejecutor lo comprueba en el historial de commits.
3. **Refactor:** se limpia el código con los tests en verde.
4. **Commit** convencional (`feat: …`, `fix: …`, `test: …`).

**Por qué pruebas de mutación:** la IA escribe tests que pasan pero que a veces no verifican nada útil (por ejemplo, comprobar que algo "no es nulo" en vez de comprobar su valor). Las pruebas de mutación cambian el código a propósito (un `>` por un `>=`) y verifican que algún test falle. Si ninguno falla, el test era hueco. Thoughtworks lo subió a "Adopt" en noviembre de 2026 justamente por los tests generados por IA. Herramientas: mutmut (Python), StrykerJS (JS/TS).

### Fase 6: Release y producción

| Qué | Por qué |
|---|---|
| **Entornos separados**: local → staging → producción | Probar en algo igual a producción sin riesgo |
| **Deploy automático desde `main`** tras CI verde | Sin pasos manuales que se olviden |
| **Smoke tests** después de cada deploy | Detectar en minutos si algo se rompió |
| **Se promueve la misma imagen** probada en staging (por su *digest*, no reconstruyendo) | Lo que llega a producción es exactamente lo que se probó |
| **Rollback probado** | Si falla, volver atrás en un comando. Volver atrás la **aplicación** es fácil; los **datos** no (abajo) |
| **Migraciones expandir → migrar → contraer** | El esquema nuevo convive con la versión anterior de la app: primero se agrega (columnas, tablas), después se copian datos con un *backfill* reanudable, y **solo en una release posterior** se borra lo viejo. Así la versión anterior siempre puede volver |
| **Cuándo seguir hacia adelante** | Si la migración ya produjo efectos externos (correos, pagos, integraciones), revertir puede ser peor: el runbook dice cuándo se corrige con una versión nueva en vez de volver atrás |
| **Versionado semántico + changelog automático** | Saber qué cambió en cada versión |
| **Observabilidad**: logs estructurados, métricas, trazas (OpenTelemetry), rastreo de errores, alertas | Enterarte de un problema antes que tus usuarios |
| **Backups automáticos + prueba de restauración** | Un backup que nunca restauraste no es un backup. La prueba se hace **con volumen representativo**, mide el tiempo real contra el RTO del brief, incluye recuperar las llaves de cifrado y define qué pasa con las escrituras posteriores al backup (con PostgreSQL, recuperación a un punto en el tiempo) |
| **Runbook** (`docs/operacion/runbook.md`) | Qué hacer cuando suena una alerta |

### Fase 7: Aprendizaje continuo

- Cada vez que repites una tarea, la skill `registrar` (`/speckit-flujo-registrar`) la anota en `.flujo/registro.md`.
- Al cerrar una funcionalidad o un proyecto, la skill `cosechar` revisa el registro y **propone skills nuevas** (para Claude y Codex a la vez).
- Si un revisor encuentra el mismo error dos veces, se convierte en **regla** en AGENTS.md (sección `## Code Review Rules`, que Codex usa en GitHub) o en un hook.

### La capa de documentación (durante todo el proyecto)

El conocimiento no puede vivir en la memoria de un agente: cada cuenta tiene la suya y no se ven entre sí. Vive **en el repo**:

| Capa | Qué guarda | Quién la mantiene |
|---|---|---|
| **Cerebro** (`docs/cerebro/`) | Reglas vigentes, decisiones con fecha (solo se agregan), pendientes, glosario | El coordinador, cada vez que decides algo (protocolo `COMO-ACTUALIZAR.md`) |
| **ADRs** (`docs/adr/`) | Decisiones de arquitectura con su porqué | El arquitecto; las cambias solo tú |
| **Specs** (`specs/`) | Qué hace cada funcionalidad | Spec Kit |
| **Obsidian** | La misma carpeta `docs/` vista como bóveda: enlaces, grafo, búsqueda | Tú, para leer y navegar |
| **graphify** (repos existentes) | Mapa del código como grafo, exportable a Obsidian | Se regenera al cambiar el código |

Así cualquier agente, de cualquier cuenta, empieza leyendo `docs/cerebro/00-LEEME-PRIMERO.md` y sabe dónde está todo.

---

## 5. Seguridad: lo que tienes que saber

La seguridad tiene dos frentes: **el código que produces** y **los agentes que lo producen**.

### 5.1 El código

| Riesgo | Control en el kit | Dónde |
|---|---|---|
| Secretos en el código o el historial | Gitleaks bloquea el commit; `.env*` en `.gitignore`; `env.example` sin valores | pre-commit + CI |
| Inyección (SQL, comandos, XSS) | Semgrep + reglas de la constitución (consultas parametrizadas, escapar salida) | CI + revisión |
| Dependencias vulnerables | Dependabot / revisión de dependencias en PRs; Trivy | CI |
| **Paquetes inventados por la IA** ("slopsquatting") | Skill `verificar-paquete`: antes de añadir una dependencia comprueba que existe, su antigüedad, descargas y publicador | Hook al añadir dependencias |
| Cadena de suministro de CI | GitHub Actions fijadas por **SHA**, permisos mínimos del token, OIDC en vez de claves largas | `.github/workflows` |
| Postura general del repo | OpenSSF Scorecard semanal | CI programado |
| Cabeceras HTTP y configuración | Checklist de seguridad en cada spec | Spec + revisión |

Sobre los paquetes inventados: los modelos de 2026 todavía inventan nombres de paquetes en un 4-6 % de las respuestas, y varios modelos inventan **los mismos** nombres, que los atacantes registran. En enero de 2026 se encontró un paquete npm inventado (`react-codeshift`) que se había propagado a cientos de repos a través de archivos de skills generados por IA.

### 5.2 Los agentes

OWASP publicó en 2026 su primer **Top 10 para aplicaciones agénticas**, y en el Top 10 de LLM la **inyección de prompt** sigue en primer lugar. Para un agente de código, cualquier archivo, issue, página web o salida de herramienta puede traer instrucciones escondidas.

Controles del kit:

- **Permisos de Claude** (`.claude/settings.json`): `deny` para leer `.env`, `secrets/**` y credenciales. Las reglas `deny` se cumplen en todos los modos.
- **Sandbox** activado para comandos de Bash, con red limitada a dominios necesarios y variables como `GITHUB_TOKEN` ocultas. **Ojo en Windows:** el sandbox de shell de Claude funciona en macOS, Linux y WSL2; en Windows nativo los comandos **no** quedan aislados. Para ejecutar código no confiable se usa WSL2 o el contenedor del modo aislado.
- **Codex** con sandbox siempre, **fijado por el lanzador en cada papel**: `read-only` para revisores y `workspace-write` con `approval_policy = "on-request"` para workers que editan. `read-only` solo es el valor por defecto de `codex exec`; en modo interactivo, dentro de un repo git, Codex suele arrancar con escritura. Nunca `danger-full-access`.
- **Revisores en solo lectura**, en una sesión propia: un subagente de Codex **hereda** los permisos de quien lo lanzó, aunque su `.toml` diga otra cosa.
- **Nada de saltarse permisos** (`bypassPermissions`, YOLO de Orca, `--dangerously-bypass-approvals-and-sandbox`) en proyectos reales. `flujo doctor` revisa la configuración de Orca.
- **Quien ejecuta no es quien revisa:** el código del PR (tests, la app) corre en un ejecutor desechable sin secretos; el revisor solo lee el diff y los resultados ([DISENO-KIT §4.2](DISENO-KIT.md#42-verificación-cómo-se-sabe-que-algo-está-terminado)).
- El contenido externo (webs, issues, archivos de terceros) se trata como **datos, no instrucciones**.
- **Skills y plugins de terceros** solo después de leerlos completos y fijados a un commit. En 2026 se encontraron 76 skills maliciosas en una auditoría de 3.984. Reglas en [HERRAMIENTAS.md § 1](HERRAMIENTAS.md#1-regla-de-oro-para-todo-lo-externo).
- **Los archivos de contexto son código:** un `AGENTS.md` o `CLAUDE.md` en un PR o en una carpeta descargada puede secuestrar al agente. Los cambios a `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.codex/` y `.agents/` pasan por CODEOWNERS (revisión humana obligatoria), y nunca se abre un repo desconocido con un agente en modo automático.
- `.claude/settings.local.json` siempre en `.gitignore`: hay repos públicos con claves filtradas por subir ese archivo.
- `"attribution": false` en `.claude/settings.json`: los commits salen solo a tu nombre, por configuración y no por una regla que el agente puede olvidar.

---

## 6. Definición de terminado

Hay dos definiciones: la **completa**, para funcionalidades, y la **del carril rápido**, para cambios pequeños (en esta, las casillas de spec y `converge` se sustituyen por la evidencia según el tipo de cambio de la Fase 5; el resto se mantiene).

Una funcionalidad está terminada solo si **todo** esto es verdad:

- [ ] La spec está aprobada y el código la cumple (`converge` sin pendientes).
- [ ] El ejecutor corrió `flujo verificar` (la app de punta a punta) y la evidencia (comandos, salidas, capturas) está guardada, ligada al SHA.
- [ ] Cada criterio de aceptación tiene al menos un test, y los flujos principales tienen un E2E.
- [ ] Si hay recursos protegidos: **tests negativos de autorización** (otro usuario, otro rol, otra organización), también en listados, exportaciones y trabajos en segundo plano.
- [ ] Todos los tests pasan; la cobertura no bajó; mutación aceptable en módulos críticos.
- [ ] Lint, formato y chequeo de tipos en verde.
- [ ] Sin secretos (Gitleaks), sin hallazgos altos de Semgrep/Trivy.
- [ ] Revisión del revisor principal (la otra familia de modelos) sobre **el último commit**; hallazgos corregidos o justificados por escrito.
- [ ] Si toca datos personales: sección de privacidad de la spec cumplida (minimización, retención, logs sin datos personales).
- [ ] Licencias de las dependencias nuevas aceptadas por la política del proyecto.
- [ ] Interfaz: axe sin errores, **prueba manual** de teclado, foco, zoom y lector de pantalla en los recorridos críticos, y captura comparada con el mockup (estados de error, carga y vacío incluidos).
- [ ] Si cambia el esquema de datos: migración compatible con la versión anterior (expandir → migrar → contraer).
- [ ] Documentación actualizada (README, ADR si hubo decisión nueva, runbook si cambia la operación).
- [ ] CI verde en el PR, **aprobado y fusionado por ti** en GitHub (desde otro dispositivo) sobre ese SHA, con el ruleset de [DISENO-KIT §8.3](DISENO-KIT.md#83-las-puertas-de-punta-a-punta) activo (un commit que cambia el diff anula la aprobación).

---

## 7. Estructura de un proyecto creado con el kit

```text
mi-proyecto/
├── AGENTS.md                  # Fuente única de instrucciones (Codex y Claude)
├── CLAUDE.md                  # @AGENTS.md + lo específico de Claude
├── .specify/                  # Spec Kit: memoria, plantillas, scripts
│   └── memory/constitution.md # Reglas no negociables
├── .claude/
│   ├── agents/                # Subagentes con su modelo (revisor, test-writer, …)
│   ├── skills/                # Skills de Spec Kit + del kit (/speckit-*)
│   └── settings.json          # Permisos (deny .env), sandbox, hooks
├── .agents/skills/            # Las mismas skills para Codex ($speckit-*)
├── .codex/
│   ├── agents/*.toml          # Subagentes de Codex con modelo y esfuerzo
│   ├── config.toml            # Config del proyecto para Codex
│   └── hooks.json             # Mismos controles que Claude
├── .github/workflows/         # CI: tests, lint, seguridad, scorecard
├── .pre-commit-config.yaml    # Gitleaks, formato, lint
├── specs/NNN-funcionalidad/   # spec.md, plan.md, tasks.md, contratos
├── docs/
│   ├── cerebro/               # LÉEME PRIMERO: reglas, decisiones, pendientes, glosario
│   ├── brief.md
│   ├── evaluacion-bases.md    # Fase 1.5: candidatos open source y puntaje
│   ├── adr/                   # Decisiones de arquitectura
│   ├── seguridad/             # amenazas.md, autorizacion.md
│   ├── diseno/                # Mockups elegidos + tokens.json
│   └── operacion/runbook.md
├── .flujo/registro.md         # Tareas repetidas → futuras skills
├── src/ …                     # Código (estructura según el stack)
└── tests/ …
```

---

## 8. Cómo está construido el kit (lo que vamos a programar)

El kit **no es una plantilla para copiar y pegar**. Se apoya en los mecanismos oficiales para que se pueda actualizar sin romper nada:

| Pieza | Mecanismo oficial | Contenido |
|---|---|---|
| **Preset** `flujo` | Spec Kit presets | Plantillas propias: constitución con TDD y seguridad, spec con secciones de seguridad y no funcionales, tareas con test primero |
| **Extensión** `flujo` | Spec Kit extensions (`extension.yml`) | Comandos `speckit.flujo.*`: brief, amenazas, ui-mockups, revisar-spec, revisar-final, registrar, cosechar. Hooks: `after_tasks` → revisar-spec; `after_implement` → revisar-final |
| **Plantilla de proyecto** | Archivos del repo | AGENTS.md, CLAUDE.md, subagentes de Claude y Codex, settings, hooks, CI, pre-commit |
| **CLI `flujo`** | Python + uv | `flujo doctor`, `flujo nuevo <nombre>`, `flujo actualizar` |

Para que los subagentes existan **igual en Claude y en Codex**, se sigue el enfoque de [wshobson/agents](https://github.com/wshobson/agents): cada agente se escribe **una vez** en Markdown con un alias de modelo (`opus`, `sonnet`, `haiku`), y un generador produce `.claude/agents/*.md` y `.codex/agents/*.toml` con el modelo equivalente.

**Lo comprobado en la práctica (Spec Kit v1.4.4 en Windows, 2026-11-27):**

- `specify init --integration claude` y luego `specify integration install codex` dejan **las dos integraciones juntas** (`.claude/skills/speckit-*` y `.agents/skills/speckit-*`). En Windows usa los scripts de PowerShell automáticamente.
- Spec Kit ya trae un **workflow con puertas** (`review-spec`, `review-plan`). No hay que inventarlas: se conectan con las *gates* de Orca.
- Los **presets** funcionan como se esperaba: uno de prueba con la estrategia `append` agregó una sección de "Seguridad y privacidad" a la plantilla de spec **sin copiar la plantilla base** (verificado con `resolve-template.ps1` y con `specify artifact info`). Así el kit no tiene que mantener copias de las plantillas de Spec Kit.
- **`specify bundle`** existe, pero un bundle **no lleva dentro** los presets ni las extensiones: solo el manifiesto. Las piezas tienen que salir de un catálogo o estar instaladas. Para el kit, la entrega es: la CLI `flujo` instala el preset y la extensión desde el repo del kit (`--dev`) o desde un **catálogo privado** del kit en GitHub, y el manifiesto del bundle queda para fijar versiones.
- El catálogo comunitario está en modo **"solo descubrimiento"**: nada se instala sin revisarlo antes. Es la misma regla que aplicamos a todo lo externo.

- **Extensiones probadas:** una extensión de prueba con el comando `speckit.flujo.revisar-spec` y un hook `after_tasks` se registró como skill `speckit-flujo-revisar-spec` **solo en Claude** (la integración activa). Tras `specify integration use codex` apareció también en `.agents/skills/`, y Claude la conservó.

Detalle técnico importante (comprobado): Spec Kit registra extensiones y presets **solo en la integración activa**. `flujo nuevo` instala Claude y Codex y activa cada una por turno para que las dos reciban los comandos.

**Cómo se escribe cada comando** (en esta guía se usa el nombre interno; al instalar, `flujo doctor` genera esta tabla para el proyecto y comprueba que cada invocación existe):

| Nombre interno | En Claude | En Codex |
|---|---|---|
| `speckit.specify` | `/speckit-specify` | `$speckit-specify` |
| `speckit.flujo.revisar-spec` | `/speckit-flujo-revisar-spec` | `$speckit-flujo-revisar-spec` |
| `speckit.flujo.registrar` | `/speckit-flujo-registrar` | `$speckit-flujo-registrar` |

El propio kit se construye con este mismo flujo: spec primero, luego TDD con pytest.

---

## 9. Glosario rápido

| Término | Qué es |
|---|---|
| **SDD** | Spec-Driven Development: primero la especificación, luego el código |
| **TDD** | Test-Driven Development: primero un test que falla, luego el código que lo pasa |
| **Spec Kit** | Herramienta de GitHub que guía el SDD con comandos `/speckit-*` |
| **Constitución** | Reglas del proyecto que ningún agente puede romper |
| **ADR** | Registro de una decisión de arquitectura y su porqué |
| **Subagente** | Un agente especializado con su propio contexto, modelo y herramientas |
| **Skill** | Instrucciones empaquetadas para una tarea repetible |
| **Hook** | Script que se ejecuta automáticamente en un evento (antes de editar, al terminar…) y puede bloquear |
| **Worktree** | Una copia de trabajo aparte del mismo repo, con su propia rama |
| **CI** | Integración continua: GitHub ejecuta tests y controles en cada cambio |
| **Staging** | Entorno igual a producción para probar antes |
| **Rollback** | Volver a la versión anterior si algo falla |
| **Mutación** | Cambiar el código a propósito para comprobar que los tests lo detectan |
| **Slopsquatting** | Ataque que registra los nombres de paquetes que la IA suele inventar |

---

## Fuentes

Documentación oficial (vía Context7 y web):

- Spec Kit: [repo](https://github.com/github/spec-kit), [release v1.4.4](https://github.com/github/spec-kit/releases/tag/v1.4.4), comandos y flujo agéntico (`docs/reference/agentic-sdd.md`), integraciones (`docs/integrations/cli.md`, `codex.md`), API de extensiones (`docs/extensions/api.md`), principio test-first (`spec-driven.md`).
- Claude Code: [subagentes](https://code.claude.com/docs/en/sub-agents), [memoria y AGENTS.md](https://code.claude.com/docs/en/memory), [sandbox](https://code.claude.com/docs/en/sandboxing), [buenas prácticas](https://code.claude.com/docs/en/best-practices), [worktrees](https://code.claude.com/docs/en/worktrees), [autenticación y varias cuentas](https://code.claude.com/docs/en/authentication), [plugins](https://code.claude.com/docs/en/plugins/overview.md), [GitHub Actions](https://code.claude.com/docs/en/github-actions).
- Codex: [subagentes](https://developers.openai.com/codex/subagents), [revisión de código en GitHub](https://developers.openai.com/codex/integrations/github), [de historias de usuario a mockups](https://developers.openai.com/codex/use-cases/user-stories-to-ui-mocks), código fuente de `openai/codex` (hooks, `codex exec`, skill `imagegen`, agentes TOML), [plugin para Claude Code](https://github.com/openai/codex-plugin-cc).

Investigación y comunidad:

- [Multi-Agent TDD para apps full-stack (arXiv)](https://arxiv.org/pdf/2605.17242)
- [SDD + TDD con Codex, Daniel Vaughan](https://codex.danielvaughan.com/2026/05/22/spec-driven-development-frameworks-codex-cli-spec-kit-kiro-openspec-patterns-best-practices/)
- [Thoughtworks Radar: mutation testing](https://www.thoughtworks.com/en-br/radar/techniques/mutation-testing)
- [OWASP Top 10 LLM 2026 (CSA)](https://cloudsecurityalliance.org/articles/the-owasp-top-10-for-llm-applications-2026-what-changed-and-why-it-matters)
- [Slopsquatting (CSA research note)](https://labs.cloudsecurityalliance.org/research/csa-research-note-slopsquatting-ai-supply-chain-20260419/)
- [GitHub Actions 2026 security roadmap](https://github.blog/security/supply-chain-security/whats-coming-to-our-github-actions-2026-security-roadmap/)
- [OpenSSF Scorecard](https://github.com/ossf/scorecard)
- [Revisión cruzada Claude + Codex](https://knightli.com/en/2026/07/10/claude-code-codex-code-review-workflow/)
- Hilos de r/ClaudeCode y r/cursor (nov 2026) sobre tareas pequeñas, reglas en el repo y contexto compartido entre agentes. Datos completos en `~/Documents/Last30Days/spec-driven-development-spec-kit-claude-code-codex-tdd-raw-v3.md`.
