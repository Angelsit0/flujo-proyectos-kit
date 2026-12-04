# Contrato: comandos de la CLI `flujo` (piloto)

Reglas comunes a todos los comandos:

- **Códigos de salida**: `0` = verde; `1` = rojo (algo se comprobó y falló); `2` = uso incorrecto;
  `3` = **no corrió** o **sin verificar** (faltó algo para poder comprobar: motor apagado, sin
  sesión, permisos efectivos no confirmados, agente que no intentó la acción). Un `3` nunca se
  muestra como verde.
- **Git con el token del bot**: `core.hooksPath` apuntando a una carpeta vacía y sin configuración
  global ni de sistema (`GIT_CONFIG_NOSYSTEM=1`, `GIT_CONFIG_GLOBAL` vacío), para que ningún hook
  del repo corra con el token (FR-009).
- **Secretos antes de salir**: `revisar`, `verificar` y `pr` pasan el detector de secretos sobre lo
  que van a enviar o publicar; `pr abrir` y toda edición de un PR pasan el detector sobre el
  **título y el cuerpo finales** antes de llamar a la API; y `pr abrir` (y toda actualización de un
  PR) resuelve primero el SHA
  a subir, pasa el detector sobre **cada commit nuevo** alcanzable desde ese SHA y sube **ese SHA**
  (`<sha>:refs/heads/<rama>`), **antes** de lo cual no transfiere nada (FR-012a).
- **Revisión ligada a la evidencia**: `revisar --papel codigo` incluye en el encargo la evidencia
  vigente del HEAD y registra su identificador, digest y procedencia en el informe (FR-013).
  Mientras el ejecutor no exista, la evidencia es el resumen filtrado de `arranque.yml` para el HEAD:
  identificador = ejecución de Actions y artefacto, digest = SHA-256 del artefacto descargado,
  procedencia = `arranque`.
- **`pr listo`**: relee el índice, rechaza si hay un intento `pendiente` o una **marca duradera** de
  intento para ese PR, y exige que el último check `flujo` terminado esté en verde y que su
  `entradas=` coincida con el digest que recalcula (HEAD, base, índice, `Spec:`, etiqueta de
  workflows); toma el mismo candado local que el inicio de un intento (FR-034b). Hasta que se
  fusiona T061 (el check real), responde que el PR lo pasa el dueño y no hace nada.
- **Intentos**: `revisar` y `verificar` siguen el ciclo de `contracts/pr-y-check.md` (borrador,
  intento `pendiente`, partes, `completo`) (FR-034b).
- **Identidad**: los comandos que despachan agentes o hablan con el intermediario (`revisar`,
  `probar`, `verificar`, `probar-release`, `doctor --canarios`, `pruebas-merge`) salen con `3` si el
  SID del proceso no es el de `agentes`.
- **Salida**: texto legible en stdout; `--json` da el mismo resultado en JSON. Errores en stderr.
- **Secretos**: ningún comando imprime tokens, claves ni el contenido de archivos `.env*`.

| Comando | Qué hace | Salida principal |
|---|---|---|
| `flujo nuevo <nombre> --perfil cli [--reanudar]` | Genera el proyecto (DISENO-KIT §1.2) | Ruta del proyecto y manifiesto |
| `flujo doctor [--canarios] [--repo <dueño/repo>]` | Comprueba el proyecto y la máquina | Una línea por comprobación: `verde`, `rojo`, `sin verificar`, `no corrió` |
| `flujo revisar --papel spec\|codigo --pr <n>` | Arma el encargo, lanza al revisor, publica el informe | URL del comentario y veredicto |
| `flujo probar --tarea <T> (--spec specs/NNN-… \| --rapido <declaración>)` | Pide al intermediario correr los tests del HEAD del worktree | Resultado y ruta de la evidencia |
| `flujo verificar --pr <n>` | Pide al intermediario la verificación completa del HEAD del PR (con la spec del campo `Spec:`) y la publica | Resultado por paso y URL del comentario |
| `flujo puerta1 --spec specs/NNN-…` | Comprueba contra GitHub que la spec está en `main` y devuelve su identificador (`tree`), para la tarea de Orca. El coordinador lo corre antes de despachar | Ruta, identificador o el motivo del rechazo |
| `flujo tdd-rojo <T> --tests <node id>… --falla "<tipo>: <fragmento> @ <archivo>:<línea>" [--nombre-nuevo <modulo>[:<atributo>]]` | Repite la comprobación de `puerta1`, cambia `.flujo/estado.json` y prepara los trailers `Flujo-Tests:`, `Flujo-Falla:` y, si la falla es `ImportError`/`AttributeError`, `Flujo-Nombre-Nuevo:` (obligatorio en ese caso; research R7) del commit `test:` | Fase nueva |
| `flujo tdd-verde\|tdd-refactor <T>` | Cambia `.flujo/estado.json` | Fase nueva |
| `flujo rapido [--base <ref>] [--respuestas <archivo>]` | Dice si el cambio puede ir por el carril rápido; pregunta al coordinador lo que no deduce del diff; con todas las respuestas, el bot publica la declaración `flujo:rapido` ligada al repo, la base y el SHA. Publicarla cambia el carril del PR, así que es un **intento**: primero pasa el PR a borrador y registra el intento `rapido` como `pendiente` en el índice, y solo después publica la declaración (FR-034b) | `si` / `no` con el motivo, las preguntas pendientes o la URL de la declaración |
| `flujo pr abrir --titulo <t> [--cuerpo <archivo>] [--spec specs/NNN-…] [--borrador]` | Push de la rama y PR con la identidad del bot, asignado al dueño; en PR de código escribe el campo `Spec:` de la descripción (FR-034a). Se niega si el HEAD ya es el de otro PR abierto (un HEAD por PR, contrato del check). Los PR se abren como borrador hasta tener evidencia e informe | URL del PR |
| `flujo pr listo --pr <n>` | Saca el PR de borrador cuando el check `flujo` está en verde | Estado del PR |
| `flujo pr cotejar --pr <n>` | Durante el arranque (PILOTO.md §0, paso 9): recupera las partes vigentes del último intento de revisión del HEAD (y, en un PR de código, de la evidencia que cita), las lee dos veces (al empezar y al terminar), compara sus bytes con los digests esperados del índice y publica el resultado como comentario `flujo:cotejo` del bot, con el inicio de la lectura. Hasta T015 lo hace el script provisional del bot | `integro` / `alterado` por parte y URL del comentario |
| `flujo probar-release --repo <r> --tag <t> --activo <a>` | Pide al intermediario probar el wheel de una release, descargado por él (FR-036a) | Resultado, SHA-256 del wheel y commit del tag |
| `flujo pruebas-merge --repo <dueño/repo>` | Guía y registra las pruebas de merge | Ruta del registro |
| `flujo medir <funcionalidad>` | Registra las mediciones de la funcionalidad | Línea agregada a `docs/piloto/mediciones.md` |

Precondiciones específicas:

- `probar` y `verificar` (carril de código): el pedido nombra la spec (`--spec` o el campo `Spec:`
  del PR); el **intermediario** comprueba con datos de GitHub que está en `main` y que el candidato
  parte de un `main` que la contiene (FR-022). Si no, sale con `1` y lo dice. Sin spec, solo se
  acepta el carril rápido, cuya elegibilidad decide la lógica de la base.
- `verificar` y `revisar`: el SHA es el HEAD del PR en el momento de pedir; si cambia mientras
  corren, el resultado se publica marcado como `vencido`.
- `revisar`: no acepta argumentos para el revisor (modelo, sandbox, esfuerzo): son fijos por papel.
