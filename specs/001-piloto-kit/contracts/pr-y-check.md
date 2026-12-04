# Contrato: publicación en el PR y check `flujo`

## Comentarios del bot

Cada informe o evidencia es un comentario del bot en el PR, completo, que empieza con:

```text
<!-- flujo:<tipo> pr=<n> sha=<sha> papel=<papel> tarea=<t> intento=<n> parte=<i>/<k> -->
```

`<tipo>`: `revision` | `evidencia` | `rapido` | `cotejo` (este último solo durante el arranque y
el check no lo cuenta como entrada; ver "Durante el arranque"). Una `revision` de papel `codigo` lleva además
`evidencia=<id> digest=<sha256> procedencia=ejecutor|arranque` de la evidencia que leyó. Una
declaración `rapido` lleva, en un bloque JSON:

```json
{
  "repo": "Angelsit0/flujo-prueba",
  "base_sha": "<40 hex: merge-base usado para el diff>",
  "head_sha": "<40 hex>",
  "tipo_de_cambio": "error | texto | configuracion | dependencia | test-inestable",
  "agrega_funcionalidad": false,
  "datos_personales": false,
  "contrato": false,
  "decision_arquitectura": false,
  "evidencia_tipo": { "notas_version": null, "motivo": null, "test_retirado": null,
                      "criterio": null, "cobertura": [] }
}
```

En `test-inestable`, `cobertura` lista al menos un *node id* que queda en el HEAD y comprueba el
criterio (preexistente o nuevo); vacía → no es carril rápido.

La evidencia que solo existe al ejecutar (humo en base y HEAD, arranque con la configuración nueva,
tests de cobertura en verde) no va en la declaración: la produce `verificar` en su paso "evidencia del tipo".

Si falta alguna respuesta, alguna vale `true`, `base_sha` no es el `merge-base` real del HEAD con
`main`, o falta la evidencia de su tipo (FR-052a), no es carril rápido. Si el contenido supera 65.536 caracteres se parte en
`k` comentarios numerados. El texto del revisor y las salidas del ejecutor van dentro de bloques de
código, como datos. Antes de publicar, el contenido pasa el detector de secretos (FR-012a).

## Descripción del PR

- Campo `Spec: specs/NNN-… @ <tree>` en los PR de código (FR-034a, FR-022a): ruta e identificador
  Git de la carpeta de la spec en `main`. Lo escribe `flujo pr abrir --spec`.
- Índice entre `<!-- flujo:indice -->` y `<!-- /flujo:indice -->`: tabla SHA → tipo → papel →
  intento → estado (`pendiente` | `completo`) → enlaces a sus partes → **SHA-256 esperado de cada
  parte**, que el bot escribe al marcar el intento `completo`. El check recupera cada parte y la
  compara con su digest esperado: una parte editada (aunque conserve encabezado y veredicto) o
  ausente hace fallar el check hasta que se publique un intento nuevo. Editarlo dispara el evento
  `edited`, que vuelve a correr el check.
- **Ciclo de un intento** (FR-034b), bajo un candado local: (0) escribe la **marca duradera** del
  intento en el perfil de `agentes`; (1) el bot pasa el PR a borrador; (2) agrega al índice el
  intento como `pendiente` (el check vuelve a correr y falla); (3) publica las partes; (4) marca el
  intento `completo` en el índice (el check vuelve a correr); (5) retira la marca. Si se corta en
  cualquier punto, o el detector de secretos frena la publicación, la marca y el borrador quedan, y
  `pr listo` no lo saca de ahí hasta reconciliar el intento con GitHub.
- **Durante el arranque** (hasta que se fusiona T061, cuando el check real publica `entradas=`),
  `pr listo` no saca de borrador los PR del kit: lo hace el dueño con la regla **por papel** de
  PILOTO.md §0, paso 9:
  - **Todos los papeles:** el informe es el **último intento de revisión** del HEAD, con veredicto
    admisible, sin intentos pendientes, y está **íntegro**: el bot recupera todas sus partes
    vigentes, compara los bytes de cada una con su digest esperado del índice y publica el
    resultado en un comentario `flujo:cotejo` (HEAD, intento, digest esperado y obtenido por parte,
    `integro` o `alterado`). El cotejo vale solo si es posterior a la última edición de cualquier
    comentario del PR; si no, se repite.
  - **`spec`:** nada más. Un PR de spec no produce verificación (no hay `evidencia_id`).
  - **`codigo`:** además, la evidencia que cita el informe (identificador, digest, procedencia) es
    el **último intento de verificación** del HEAD, en verde, y también está íntegra en el cotejo.
    Excepción: el PR de andamiaje (fase 1), que no tiene `arranque.yml` en su base; lo juzgan la
    revisión y el dueño.
- Los PR se abren como **borrador** y solo `flujo pr listo` los pasa a "listo para revisar", con el
  check en verde. GitHub no permite fusionar un borrador.

## Check `flujo`

- **Evento**: `pull_request_target` (`opened`, `synchronize`, `reopened`, `edited`,
  `ready_for_review`, `labeled`, `unlabeled`). Corre la definición y el código de la **rama base**. Nunca hace checkout del
  PR ni ejecuta su código; lee el PR por la API como datos estructurados y **falla** si la lista de
  archivos llega incompleta o truncada.
- **Permisos**: `contents: read`, `pull-requests: read`.
- **El CI de GitHub no se consume**: es informativo (FR-034). La verificación que decide es la
  evidencia del ejecutor.
- **Rama actualizada**: el ruleset A exige que la rama esté al día con `main` (FR-034c); si `main`
  cambia, el PR necesita un SHA nuevo y todo el conjunto vigente se repite.
- **Primero, `specs/**`**: si el PR toca algo bajo `specs/` (las dos rutas de cada renombrado), solo
  puede ser de tipo `spec`; si la rama no tiene la forma `NNN-nombre`, falla (FR-022a).
- **Decide el tipo** con la lógica de la base:
  - `spec` si la rama tiene la forma `NNN-nombre` (constitución). **Todos** los archivos cambiados,
    con las dos rutas de cada renombrado, tienen que estar dentro de un único `specs/NNN-…/` con el
    mismo `NNN`; si no, falla y lista los que sobran.
  - `rapido` si hay un comentario `flujo:rapido` para el HEAD **y** la clasificación de la base
    sobre el diff completo (las dos rutas de cada renombrado) lo admite (FR-052). Si toca una ruta
    excluida, falla aunque el comentario diga otra cosa.
  - `codigo` en cualquier otro caso.
- **Conjunto vigente**: por cada papel cuenta solo el **último intento** publicado para el HEAD
  exacto del PR, y solo si están **todas** sus partes (`k/k`) y su encabezado coincide en `pr` y
  `sha`. Un comentario de otro SHA no cuenta, aunque el diff sea igual. Solo cuentan los comentarios
  del bot (`flujo-bot-angelsit0[bot]`).

| Tipo | Requisito sobre el conjunto vigente |
|---|---|
| `spec` | `revision` con `papel=spec` y veredicto `listo` o `listo-con-cambios` |
| `codigo` | `evidencia` `papel=verificar` en verde con **todos** los pasos de la lista fija **y** `revision` `papel=codigo` con veredicto `listo` o `listo-con-cambios` cuyo identificador y digest de evidencia son los de esa `evidencia` **y** la ruta e identificador del campo `Spec:` coinciden con la carpeta en la base **y** con los que registran la evidencia y el informe |
| `rapido` | declaración `rapido` completa para el HEAD y su `base_sha` real, con todas las respuestas y ninguna que exija spec, admitida por la clasificación de la base + `evidencia` `papel=verificar` en verde con todos los pasos, con la misma declaración **y con la evidencia de su tipo** (FR-052a) + `revision` `papel=codigo` con veredicto admisible, ligada a esa evidencia, que **confirma** cada respuesta de la declaración |

`no-listo`, un último intento en rojo o `no-corrio`, un intento `pendiente` para el HEAD o un
conjunto incompleto → el check falla.

- **Salida**: el resumen del check lista qué encontró, qué falta y qué sobra, con enlaces, y la
  línea `entradas=<sha256>` sobre la concatenación canónica de: HEAD, SHA de la base, bloque del
  índice, el SHA-256 del **contenido recuperado** de cada parte que el índice enlaza (una parte que
  no se recupera hace fallar el check), campo `Spec:` y, si existe, la etiqueta
  `workflows-revisados` con el actor que la puso.
- **Comentarios editados o borrados**: un workflow de la base (`issue_comment`, tipos `edited` y
  `deleted`, permiso `actions: write` y nada más) vuelve a correr la última ejecución del check
  `flujo` del HEAD ante **toda** edición o eliminación de un comentario en un PR, sin filtrar por su
  contenido (una edición que quita el encabezado `flujo:` también cuenta). El check recalcula con
  las partes que quedan y sus digests.
  **La reevaluación queda pendiente hasta que la cumple una ejecución posterior a la edición**
  (ronda 10): el check anota en su resumen el instante en que terminó de leer las partes
  (`leido=<fecha ISO>`). El workflow de comentarios toma la fecha del evento de la edición y, si la
  última ejecución del check del HEAD está en curso, **espera a que termine** y la vuelve a correr; no
  termina hasta ver una ejecución **terminada** cuyo `leido` sea posterior a esa fecha. Sus
  ejecuciones no se cancelan entre sí (`concurrency` por PR con `cancel-in-progress: false`), así
  que dos ediciones seguidas dejan cada una su propia reevaluación. Si no puede confirmarlo (tiempo
  agotado, error de la API), termina en **fallo**, visible en el PR, y el dueño no pasa el PR a
  "listo" ni lo fusiona mientras haya un fallo de este workflow posterior al último verde del check.
  `flujo pr listo` recalcula ese digest y solo saca el PR de borrador si el último check terminado
  está en verde **y** su `entradas` coincide, no hay ningún intento `pendiente`, no queda ninguna
  marca duradera de intento para ese PR y no hay ninguna ejecución del workflow de comentarios en
  curso o fallida posterior a ese verde (FR-034b).
- **Configuración por repositorio** (leída de la base): `rapido_produccion_exige_tdd`. En el repo
  del kit vale `true`: un rápido que toca producción **en cualquier commit** desde la base (rutas y
  secciones de cada commit, no solo del diff final) exige el recorrido TDD de FR-023 además de la
  evidencia de su tipo (FR-052a).
- **Lo que este check no garantiza** (se prueba y se registra en T016): que ningún otro workflow
  pueda producir un check con el mismo nombre que el ruleset acepte. El ruleset identifica la
  aplicación (GitHub Actions), no el workflow. Mientras eso no esté descartado, el check falla todo
  PR que agregue o cambie archivos en `.github/workflows/` salvo que tenga la etiqueta
  `workflows-revisados` **puesta por el dueño** (el check comprueba en los eventos del PR quién la
  puso), y el dueño lo ve además por CODEOWNERS.

En v0.1 el check bloquea automáticamente; lo que no demuestra es que los comentarios del bot sean
infalsificables (DISENO-KIT §8.3).
