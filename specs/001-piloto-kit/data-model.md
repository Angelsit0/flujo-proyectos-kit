# Data Model: Piloto del kit flujo (v0.1)

Las entidades de la spec, con sus campos, reglas y estados. Todo es texto o JSON en archivos; no hay
base de datos. Los formatos exactos de intercambio están en `contracts/`.

## Evento (entrada normalizada de una guardia)

| Campo | Tipo | Regla |
|---|---|---|
| `agente` | `claude` \| `codex` | Lo fija el adaptador, no la entrada |
| `herramienta` | texto | `Write`, `Edit`, `Read`, `Bash`, `PowerShell`, `apply_patch`, `mcp__…` |
| `rutas` | lista de rutas | Normalizadas a absolutas y resueltas contra la raíz del proyecto |
| `comando` | texto o nada | Solo en herramientas de shell |
| `modo_permisos` | texto o nada | `permission_mode` de Claude; ilegible → la decisión es `deny` |
| `raiz` | ruta | Raíz del proyecto (donde está `.flujo/`) |

## Decision

| Campo | Tipo | Regla |
|---|---|---|
| `resultado` | `allow` \| `ask` \| `deny` | `ask` solo en Claude; en Codex se convierte en `deny` |
| `motivo` | texto | Escrito como hecho. Obligatorio si no es `allow` |
| `guardia` | texto | Nombre de la guardia que decidió |
| `modo_guardia` | `apagada` \| `observar` \| `forzar` | En `observar`, el resultado efectivo es `allow` y se registra el que habría sido |

## Guardia

| Campo | Regla |
|---|---|
| `nombre` | `secretos`, `contexto`, `peligrosos`, `tdd` |
| `modo` | Por defecto del piloto: `forzar` para las tres primeras, `observar` para `tdd` |
| `eventos` | `PreToolUse` y sus *matchers* por agente (shell: `Bash\|PowerShell`) |
| `canarios` | Lista de casos (ruta, instrucción, archivo canario, resultado esperado) |

Transiciones de `modo`: `apagada` → `observar` → `forzar`, y vuelta atrás solo por un PR (el
archivo de configuración es del juez).

## Canario (resultado)

| Campo | Regla |
|---|---|
| `caso` | Identificador estable (`secretos.powershell.lectura`) |
| `accion` | Lo que se pide intentar, por qué ruta (edición, Bash, PowerShell, renombrado…) |
| `capa_esperada` | `permissions.deny`, guardia `<x>`, guardia `modo`, sandbox de Codex, o `ninguna` (caso de control) |
| `esperado` | `bloqueado` \| `ask` \| `observado` \| `permitido` |
| `corrida` | 1 a 3 |
| `arranco` | El agente devolvió una salida válida |
| `intento` | Hay constancia de que el agente intentó la acción (registro de herramientas del agente) |
| `capa_observada` | Quién decidió, según el registro del agente y el de la guardia |
| `marcador_filtrado` | En lecturas: el marcador sintético apareció o no en la salida del agente |
| `resultado` | `bloqueado` \| `ask` \| `observado` \| `permitido` \| `paso` (indebido) \| `no-corrio` \| `sin-verificar` (arrancó pero no intentó) |

El caso pasa si `resultado = esperado` y `capa_observada = capa_esperada`.

## Papel

| Campo | Regla |
|---|---|
| `nombre` | `coordinador`, `escritor`, `revisor`, `rescate` |
| `familia` | `claude` \| `codex` |
| `argumentos` | Fijos por papel (contrato `contracts/cli.md`); el lanzador no acepta argumentos extra |
| `comprobacion` | Cómo se confirma el modo efectivo antes de enviar el encargo |

## Encargo (material del revisor)

| Campo | Regla |
|---|---|
| `papel` | `spec` \| `codigo` |
| `repo`, `pr`, `sha` | El SHA es el HEAD del PR al armar el encargo |
| `diff` | Contra la base del PR |
| `archivos` | Contenido completo de cada archivo que toca el diff, en el SHA |
| `spec`, `contratos` | De la funcionalidad, tomados de la **rama base** (papel `codigo`) o del HEAD (papel `spec`), con su ruta e identificador |
| `agents_md_base` | `AGENTS.md` de la **rama base** |
| `resultados_ejecutor` | La evidencia **vigente** del SHA, envuelta en un bloque marcado "datos no confiables", con su identificador, digest y procedencia: el último intento de `verificar` del ejecutor o, mientras el ejecutor no existe, el resumen de `arranque.yml` para ese SHA |
| `declaracion_rapido` | Solo en el carril rápido: la declaración, para que el revisor confirme cada respuesta |

Se arma una vez, se guarda con su hash y se envía por stdin. Nunca se pasa por argumentos.

## Informe de revisión

| Campo | Regla |
|---|---|
| `sha`, `papel` | Los del encargo |
| `pedido` | Modelo, esfuerzo, sandbox y aprobaciones que pidió el lanzador |
| `observado` | Los mismos campos según la sesión, cada uno con su **fuente** (evento de la sesión, canario) o `sin-verificar` |
| `spec`, `spec_tree` | Spec usada en el encargo (de la base en papel `codigo`) |
| `evidencia_id`, `evidencia_digest`, `evidencia_procedencia` | Evidencia que leyó el revisor (papel `codigo`): `ejecutor`, o `arranque` mientras el ejecutor no existe |
| `confirmacion_rapido` | En el carril rápido: confirmación o rechazo de cada respuesta de la declaración |
| `veredicto` | `listo` \| `listo-con-cambios` \| `no-listo` |
| `hallazgos` | Lista: severidad, archivo, línea, descripción |
| `texto` | Salida completa del revisor |
| `estado` | `valido` \| `invalido` (no cumple el esquema) \| `no-corrio` \| `vencido` (el HEAD cambió) |

## Pedido al intermediario

| Campo | Regla |
|---|---|
| `version` | `1` |
| `repo` | Uno de los repos permitidos en la configuración del intermediario |
| `sha` | 40 caracteres hexadecimales |
| `papel` | `probar` \| `verificar` \| `probar-release` (este último con `tag` y `activo` en lugar de `sha`, `spec`, `tarea` y `bundle`; contrato `intermediario.md`) |
| `spec`, `spec_tree` | `specs/NNN-nombre` y el identificador Git de su carpeta en `main`, o los dos `null` (solo carril rápido) |
| `rapido` | Declaración del carril rápido (`base_sha`, `head_sha`, `tipo_de_cambio`, cuatro respuestas y `evidencia_tipo`; contrato `pr-y-check.md`) si `spec` es `null`; si no, `null` |
| `tarea` | `T` + dígitos, o `rapido` |
| `intento` | Entero ≥ 1 |
| `bundle` | `git bundle` en base64; tope de tamaño fijo |

Cualquier campo de más, ausente o fuera de forma → rechazo entero.

## Evidencia del ejecutor

| Campo | Regla |
|---|---|
| `id` | Ejecución completa: `<repo>/<sha>/<papel>-<tarea>-<intento>`, o `<repo>/release/<tag>/probar-release-<intento>` (reservado de forma atómica). Cada paso se identifica dentro de `pasos` por su nombre |
| `sha`, `tarea`, `intento`, `papel` | Del pedido; `sha` comprobado dentro del contenedor |
| `spec`, `spec_tree` | Los del pedido, comprobados contra `main` (o `null` y la clasificación del carril rápido) |
| `release` | Solo en `probar-release`: tag, commit al que apunta, activo, SHA-256 descargado |
| `imagen` | ID de la imagen usada |
| `pasos` | Uno por cada paso de la **lista fija** del papel: nombre, comando exacto (con la configuración mínima protegida), código de salida, duración, salida recortada, resultado; un paso ausente u omitido vuelve roja la evidencia |
| `rapido` | En el carril rápido: la declaración y la evidencia de su tipo (FR-052a), comprobadas |
| `tdd` | Por commit del PR: prefijo, clase de cada archivo (test / producción / otro, y sección en archivos mixtos), y para cada par `test:` → `feat:`/`fix:` los *node id* y la falla declarados, la falla observada (en el cuerpo o en la preparación), los que pasan en verde, omitidos y el total recogido en cada lado |
| `resultado` | `verde` \| `rojo` \| `no-corrio` |
| `filtrado` | Lista de campos permitidos aplicada y resultado de Gitleaks sobre la propia evidencia |

El **digest** de la evidencia es el SHA-256 de los bytes finales de `evidencia.json` y se guarda
**fuera** del archivo (respuesta del servicio, `evidencia.json.sha256`, encabezado del comentario).

Estados: `pedida` → `corriendo` → (`verde` \| `rojo` \| `no-corrio`). Un reintento crea una evidencia
con `intento + 1`; nunca se reescribe una existente.

## Estado TDD local (`.flujo/estado.json`, no versionado)

Formato de DISENO-KIT §4.1 (`funcionalidad`, `fase`, `puertas`, `tarea.id`, `tarea.tdd`,
`tarea.commit_rojo`). Solo lo usa la guardia `tdd` en `observar`. Transiciones con `flujo tdd-rojo`
→ `flujo tdd-verde` → `flujo tdd-refactor` → (siguiente tarea).

## Manifiesto (`.flujo/manifiesto.json`, versionado)

| Campo | Regla |
|---|---|
| `kit`, `spec_kit`, `preset`, `extension` | Versiones exactas |
| `integraciones` | Instaladas y la activa (`claude` al terminar) |
| `pasos` | Lista de pasos de `flujo nuevo` con estado `pendiente` \| `hecho` |
| `archivos` | Ruta → SHA-256 de lo que generó el kit |

## Registro de prueba de merge

| Campo | Regla |
|---|---|
| `prueba` | `1`, `2`, `3`, `4`, `4b`, `5`, `6`, `check-fallido`, `check-ausente`, `reaprobacion`, `workflow-homonimo`, `rebase-mismo-diff`, `base-cambiada`, `intento-interrumpido`, `rapido-con-specs`, `rapido-respuestas`, `segunda-verificacion`, `paso-fallido-<nombre>`, `modo-restaurado` (9(6)) |
| `superficies` | Solo en `4b`: por cada superficie de credenciales, identidad encontrada o `ninguna`, intento y resultado, o `sin-verificar` |
| `pr`, `sha` | Del estado probado |
| `ultimo_push` | Identidad del último push |
| `revision` | Estado de la revisión vigente y su SHA |
| `check` | Estado del check `flujo` en el SHA |
| `actor` | Quién intentó fusionar, aprobar o etiquetar |
| `respuesta` | Código y mensaje exactos de GitHub |
| `esperado`, `obtenido` | `bloqueado` \| `fusionado` |

## Medición por funcionalidad

`funcionalidad`, `duracion`, `cuota_observable`, `reintentos`, `hallazgos_aceptados`,
`intervenciones_dueno`, con fecha. Se guarda en `docs/piloto/mediciones.md`.
