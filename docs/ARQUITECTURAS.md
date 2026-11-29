# Arquitecturas por tipo de proyecto

Qué arquitectura y qué stack usar según **lo que se va a construir**. Son los **valores por defecto** del kit: en la Fase 2 de [FLUJO.md](FLUJO.md) el arquitecto parte de aquí, los ajusta a los requisitos del brief y deja la decisión en un ADR. Si la Fase 1.5 encontró una base open source que sirve, manda esa base.

> Investigado el 2026-11-27 (last30days, documentación oficial, web). Evidencia en [investigacion/2026-11-27-hallazgos.md](investigacion/2026-11-27-hallazgos.md). Donde la evidencia es débil, se dice.

---

## 1. Principios que valen para todo proyecto

### 1.1 Empezar simple: monolito modular

Para equipos pequeños, la recomendación de 2026 es clara: **monolito modular**. Los microservicios solo compensan con muchos ingenieros (las fuentes hablan de 30 o más) o con partes que de verdad necesitan desplegarse y escalar por separado.

- **Módulo = un área del negocio** (un *bounded context*): es dueño de sus datos y expone una API pública. Ningún módulo toca las tablas de otro.
- **Dentro de cada módulo, cortes verticales:** cada caso de uso tiene juntos su petición, su validación, su lógica y su acceso a datos. Así un agente trabaja **una funcionalidad a la vez** sin tocar todo el sistema.
- **Extraer servicios después**, cuando haya evidencia. Un monolito modular bien partido se puede dividir; un monolito enredado, no.
- **Qué cuenta como evidencia** (se mide desde la primera release, con OpenTelemetry): latencia (p95/p99) de los casos críticos, saturación de CPU, memoria y conexiones de la base, retraso de las colas de trabajos, y necesidad real de desplegar una parte con otro ritmo o de escalarla sola. El "30 ingenieros" de las fuentes es una referencia de la comunidad, no una regla: decide la medición.

### 1.2 El dominio en el centro (puertos y adaptadores)

La lógica del negocio no depende de la base de datos, del framework web ni de servicios externos. Se comunica con ellos a través de interfaces (**puertos**) que implementan **adaptadores**.

Por qué importa aquí: el dominio puro se prueba con **TDD rápido, sin base de datos ni red**. Los adaptadores se prueban con pruebas de integración. Y cambiar de proveedor (correo, pagos, almacenamiento) no toca la lógica.

### 1.3 Gobernar la arquitectura, porque el agente decide si nadie lo hace

Un estudio de 2026 ("Architecture Without Architects", IEEE ICSA) muestra que **los agentes toman decisiones de arquitectura sin que nadie las revise**: eligen frameworks, conectan integraciones, y cambiar solo el prompt produce sistemas con estructuras distintas. Lo llaman *vibe architecting*. Propone tres capas, y el kit las aplica:

| Capa | En el kit |
|---|---|
| **Reglas escritas** | `AGENTS.md` dice qué módulos existen, qué puede importar qué y qué librerías están permitidas |
| **Comprobación automática** | En CI, `import-linter` (Python) o `dependency-cruiser` (TypeScript) **fallan** si un módulo importa lo que no debe. Una regla que no se comprueba es solo un consejo |
| **Conocimiento** | Cada decisión en un **ADR**; diagramas **C4** como código |

### 1.4 Presupuesto de complejidad

Un análisis de 100 repos durante 12 meses encontró que en los repos donde la IA firmaba un quinto o más de los PR, **la complejidad solo subió donde el código también creció rápido**. El voto más alto del hilo: "si quieres código simple y mantenible, la IA no hace el proceso más rápido". Controles del kit:

- Límites en CI de complejidad por función y de tamaño por archivo.
- El refactor es un paso obligatorio del ciclo TDD, no un "después".
- Revisión con la pregunta: "¿esto agrega complejidad que la spec no pide?".

### 1.5 Contratos primero

Las APIs se definen antes del código (OpenAPI, JSON Schema o tipos compartidos) en `specs/NNN/contracts/`. Los tests de contrato fallan si alguien rompe la API. Spec Kit ya trae este orden: contratos → tests → código.

Convenciones por defecto para toda API:

| Tema | Convención |
|---|---|
| Contrato | OpenAPI 3.1 versionado en el repo; el cliente se genera desde él |
| Errores | Formato estándar *Problem Details* (RFC 9457): `type`, `title`, `status`, `detail`; nunca trazas internas hacia afuera |
| Versionado | Cambios compatibles sin versión nueva; los que rompen van en `/v2` con un período de convivencia |
| Listas | Paginación por cursor y un límite máximo de página |
| Protección | Límite de peticiones (*rate limiting*) por usuario o IP, validación de toda entrada y tamaño máximo de cuerpo |
| Operaciones con efectos | Clave de idempotencia (§ 1.6.1) |
| Autorización | Cada endpoint comprueba **sujeto, acción, recurso y ámbito** según `docs/seguridad/autorizacion.md` (§ 3.1). Un objeto de otra organización responde 404, no 403, para no revelar que existe |
| Tiempos y dinero | Fechas en UTC con ISO 8601; dinero en enteros (centavos) o decimal, **nunca** en coma flotante, con la moneda explícita |

Y para toda interfaz: **accesibilidad WCAG 2.2 AA** y textos preparados para **varios idiomas** desde el primer día (traducir después cuesta mucho más que separar los textos al principio).

### 1.6 Lo que nunca se programa a mano

| No construir | Usar |
|---|---|
| Autenticación y sesiones | Una librería o un proveedor probado (sección 3) |
| Criptografía | Las librerías estándar del lenguaje |
| Pagos | El SDK del proveedor de pagos |
| Contabilidad o facturación fiscal | Un sistema existente especializado |
| Búsqueda de texto avanzada, colas, cron distribuido | Postgres primero: búsqueda de texto y una **tabla de trabajos** como cola durable (`SELECT … FOR UPDATE SKIP LOCKED`, o una librería probada que lo haga). `LISTEN/NOTIFY` solo **despierta** al consumidor: una notificación no se guarda, y un consumidor desconectado la pierde. Un servicio dedicado solo si Postgres no alcanza |

### 1.6.1 Operaciones idempotentes

Los agentes (y las redes) **reintentan**: "un timeout te dice lo que vio quien llamó, no lo que el servidor guardó". Toda operación con efectos (cobrar, enviar, crear un pedido, escribir en un sistema externo) lleva una **clave de idempotencia** o un identificador de operación estable, de modo que repetirla no la duplique.

Lo que la spec define para cada operación idempotente:

- **Ámbito y unicidad de la clave:** por usuario o por organización, con una restricción `UNIQUE` en la base. La reserva de la clave es **atómica** (insertar y comprobar en la misma transacción): dos peticiones simultáneas con la misma clave no pueden ejecutar dos veces el efecto.
- **Misma clave, contenido distinto:** se rechaza (por ejemplo, 422), no se repite la primera respuesta en silencio.
- **Respuesta guardada** y cuánto tiempo se conserva.
- **Conciliación con el sistema externo:** si el efecto quedó a medias (se cobró pero no se guardó), cómo se detecta y se corrige.

Se prueba con un test de propiedades ("aplicar dos veces = aplicar una vez") **y** con pruebas de concurrencia (peticiones simultáneas), caída a mitad y reanudación.

### 1.6.2 Trabajos en segundo plano

Un trabajo durable vive en una tabla (o en una cola), con estado, intentos, siguiente reintento y error. El consumidor lo toma de forma atómica, lo procesa de forma idempotente y lo marca terminado. Así una caída no pierde trabajos y un reintento no los duplica.

### 1.7 Base técnica común

- **Postgres** por defecto en servidores; **SQLite** en apps locales o de escritorio. Migraciones versionadas desde el primer día, con el patrón **expandir → migrar → contraer** para que la versión anterior de la app siga funcionando con el esquema nuevo (ver la Fase 6 de [FLUJO.md](FLUJO.md)).
- **Configuración por entorno** (12-factor): nada de secretos en el código; `env.example` sin valores (sin punto inicial, porque los agentes tienen negada toda la familia `.env*`).
- **Observabilidad desde el inicio:** logs estructurados, health check y OpenTelemetry.
- **Contenedores** (Docker) para todo lo que corre en un servidor, con la misma imagen en staging y en producción.
- **Stack popular y estable por defecto.** La comunidad lo repite: la IA rinde mejor en "una app web en el framework más popular" que en proyectos raros. Lo exótico necesita un ADR que lo justifique.

### 1.8 Diagramas C4 como código

Cada proyecto tiene, como mínimo, los niveles 1 (**contexto**: el sistema y quién lo usa) y 2 (**contenedores**: apps, bases de datos, servicios). Se escriben como texto versionado:

- **Mermaid** dentro del Markdown: GitHub lo muestra directamente. Es el valor por defecto.
- **Structurizr DSL** cuando hay varias vistas de un mismo modelo. Su servidor MCP **valida** el modelo, y un agente puede detectar cuándo el código se desvió del diagrama.

---

## 2. Perfiles por tipo de proyecto

Los perfiles marcados como **primer corte** son los que el kit trae listos primero. Los demás se agregan después. Dentro del primer corte, el **piloto (v0.1) es solo el perfil CLI**: los demás se agregan uno por uno cuando el piloto haya demostrado el ciclo completo ([DISENO-KIT §10](DISENO-KIT.md#10-cómo-se-construirá-el-kit-después-de-la-revisión)).

### 2.1 App web full-stack (sistema interno, SaaS, portal) · primer corte

| Pieza | Por defecto | Alternativa (con ADR) |
|---|---|---|
| Arquitectura | Monolito modular + cortes verticales | Frontend y API separados si hay varios clientes (web + móvil) |
| Lenguaje | TypeScript estricto | — |
| Framework | Next.js (React) | Nuxt (Vue): su CLI v4 se describe como muy buena para agentes |
| Interfaz | Tailwind + **shadcn/ui** (sección 4) | — |
| Datos | Postgres + ORM tipado con migraciones (p. ej. Drizzle) | Prisma |
| Autenticación | **Better Auth** (MIT, autoalojado, datos en tu base, 2FA, passkeys, roles) | Proveedor gestionado (Clerk) si no quieres operar la autenticación |
| Tests | Vitest (unidad e integración) + **Playwright** (end-to-end) + axe (accesibilidad) | — |
| Calidad | pnpm, ESLint o Biome, chequeo de tipos en CI, `dependency-cruiser` | — |

### 2.2 API o servicio backend · primer corte

| Pieza | Por defecto | Alternativa |
|---|---|---|
| Arquitectura | Puertos y adaptadores; módulos por dominio | — |
| Lenguaje y framework | **Python + FastAPI** | TypeScript + Hono o NestJS si el equipo es TypeScript |
| Herramientas Python | **uv** (entornos y dependencias), **Ruff** (lint y formato), **ty** o **Pyright** (tipos) | — |
| Datos | Postgres + SQLAlchemy 2 + Alembic | — |
| Contrato | OpenAPI generado y versionado; tests de contrato | — |
| Tests | pytest + pruebas de propiedades (Hypothesis) en el dominio + mutmut en módulos críticos | — |
| Límites | `import-linter` en CI | — |

### 2.3 App de escritorio · primer corte

| Pieza | Por defecto | Cuándo otra |
|---|---|---|
| App con interfaz rica | **Tauri 2** (núcleo en Rust, interfaz web). Instaladores de unos 3-10 MB frente a 120-200 MB de Electron | **Electron** si se necesita su ecosistema (casi todas las apps de escritorio populares lo usan) |
| Herramienta interna sencilla | Servidor local (Python/FastAPI) en `127.0.0.1` + navegador en modo app | — |
| Datos | SQLite local, con copias de seguridad automáticas | — |
| Distribución | **Instalador firmado** + actualización verificada (solo se aceptan binarios firmados) | — |
| Seguridad | Sin puertos abiertos a la red por defecto; el acceso a sistemas externos en solo lectura salvo que la spec diga otra cosa | — |

Nota: la evidencia sobre la **seguridad** comparada de Tauri y Electron es débil (sobre todo blogs). Antes de elegir, se revisan los avisos de seguridad de cada uno.

### 2.4 App móvil

| Pieza | Por defecto | Cuándo otra |
|---|---|---|
| Framework | **Expo (React Native)**: un solo proyecto TypeScript, y es lo que mejor manejan los agentes según varias fuentes | **Nativo** (Swift/Kotlin) si la app depende mucho de funciones del dispositivo |
| Backend | El perfil 2.2 | — |

Fuente débil: buena parte del material viene de Expo mismo. Flutter queda atrás por las herramientas de IA (hay menos código Dart con el que aprendieron los modelos).

### 2.5 CLI, automatización o script de operación · primer corte

| Pieza | Por defecto | Cuándo otra |
|---|---|---|
| Lenguaje | **Python + uv** (Typer para la CLI) | **Go** si hay que distribuir un solo binario sin dependencias |
| Diseño | Cada paso **idempotente** (se puede repetir sin dañar nada) y con `--dry-run` | — |
| Tests | pytest con datos de ejemplo (*fixtures*) que imitan los reales, sin datos personales | — |

### 2.6 Datos, integración e IA

| Caso | Patrón |
|---|---|
| Integrar con un sistema heredado | **Capa anticorrupción:** un adaptador traduce el modelo del sistema viejo al nuestro. Solo lectura por defecto; escribir en el sistema externo necesita una puerta humana |
| Pipelines de datos | Pasos como funciones puras e idempotentes; Polars o DuckDB; una huella (hash) de cada entrada y salida para auditar |
| Funciones con LLM dentro del producto | El LLM detrás de un puerto; evaluaciones automáticas como tests; entradas del usuario tratadas como no confiables (OWASP LLM Top 10) |

### 2.7 Extensión de una plataforma adoptada

Si la Fase 1.5 eligió una plataforma (ERP, CMS, eCommerce…), la arquitectura es **la de esa plataforma**: se usa su sistema de módulos, su ORM y su framework de pruebas. Reglas:

- Nunca modificar su núcleo.
- Versión fijada.
- Vigía de parches de seguridad (automatización en Orca).

---

## 3. Autenticación: guía rápida

| Situación | Elección | Motivo |
|---|---|---|
| App TypeScript, quieres tus datos en tu base | **Better Auth** | MIT, autoalojado, completo |
| Muchas apps de la empresa con un único inicio de sesión (SSO, LDAP, SAML) | **Keycloak** | Apache-2.0, estándar empresarial; requiere operarlo |
| No quieres operar autenticación | **Clerk** u otro gestionado | Delegas parches y cumplimiento; costo por usuario y datos fuera |
| Python puro | La autenticación del framework + OAuth/OIDC contra un proveedor | No inventar el manejo de sesiones |

Autoalojar significa que **tú** aplicas los parches. Eso entra en la automatización de vigilancia de seguridad.

### 3.1 Autorización: quién puede hacer qué sobre cuál

La autenticación dice **quién eres**; la autorización dice **qué puedes tocar**. Un usuario con sesión válida que pide el pedido de otra organización es el fallo más común de las APIs (OWASP API1: *Broken Object Level Authorization*), y ni el análisis estático, ni un test de inicio de sesión, ni un E2E del camino feliz lo detectan.

- **Modelo por escrito** en `docs/seguridad/autorizacion.md`: por cada recurso, qué roles pueden hacer qué acción y en qué ámbito (propio, su organización, todo).
- **Un solo punto de decisión** en el código (una función o política por recurso), no comprobaciones sueltas en cada endpoint. Las consultas filtran **siempre** por el ámbito (por ejemplo, `organizacion_id`).
- **Tests negativos obligatorios:** otro usuario, otro rol y otra organización intentan leer, listar, exportar, modificar y borrar, también a través de trabajos en segundo plano y de búsquedas.
- **Revocación:** quitar un rol o expulsar a alguien tiene efecto en las sesiones abiertas.
- **Auditoría** de las operaciones privilegiadas (quién, qué, cuándo) cuando la spec lo pida.
- Para modelos complejos (permisos compartidos, jerarquías), una librería de políticas probada con ADR, en vez de inventar una.

---

## 4. Arquitectura de interfaces

```mermaid
flowchart LR
    H[Historias de usuario] --> M[Mockups<br/>Codex $imagegen]
    M --> E{{Tú eliges}}
    E --> T[Design tokens<br/>tokens.json DTCG]
    T --> C[Componentes<br/>shadcn/ui + Tailwind]
    C --> P[Pantallas]
    P --> V[Verificación<br/>Playwright + axe + captura vs mockup]
```

| Capa | Herramienta | Por qué |
|---|---|---|
| Mockups | **Codex `$imagegen`** (gpt-image-2) | Variantes rápidas para elegir dirección; luego son solo referencia |
| Tokens | **`tokens.json`** (estándar DTCG) | Una única fuente de colores, tipos y espacios |
| Componentes | **shadcn/ui** (129K ★) + Tailwind | El código de los componentes **queda en tu repo** (no es una dependencia cerrada), y tiene **servidor MCP oficial** para que el agente busque e instale componentes reales en vez de inventarlos. Se ejecuta con una **versión fijada** (`npx shadcn@<versión> …`, nunca `@latest`), y cada componente copiado al repo anota su origen y versión en `docs/diseno/componentes.md`: al no estar en el gestor de paquetes, Dependabot no lo vigila |
| Estados de componentes | Storybook (**Evaluar**) | Útil cuando hay muchos componentes; poca evidencia reciente de su valor con agentes |
| Verificación | Navegador de Orca + **Playwright** (101K ★) + **axe** | El agente toma capturas y las compara con el mockup; la accesibilidad (WCAG 2.2 AA) bloquea si falla |

Regla para el agente de interfaz: **usar componentes del sistema de diseño, nunca estilos sueltos**. Si falta un componente, se agrega al sistema primero.

---

## 5. Lo que la comunidad advierte sobre la arquitectura con IA

- "¿Qué tan detallada tiene que ser la intención antes de que sea tan difícil de mantener como el código?" (108 votos). **Respuesta del kit:** la spec describe cada **cambio**, y la verdad del comportamiento la tienen **el código y los tests**. Las decisiones duraderas van en ADRs y en el cerebro. No se regenera el sistema desde la spec.
- "Demasiada documentación generada por IA empeora la lectura; la mejor explica lo complejo con palabras simples" (43 votos). **Regla del kit:** la documentación se escribe en lenguaje llano y tú la revisas.
- "Los archivos de contexto son código ejecutable disfrazado de documentación." **Regla del kit:** los cambios a `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.codex/` y `.agents/` requieren revisión humana (CODEOWNERS).
- "Una compuerta determinista que rechaza los PR que no pueden probar el arreglo; ningún modelo califica al modelo." **Regla del kit:** la decisión final de CI la toman tests y herramientas, no la opinión de un modelo.
