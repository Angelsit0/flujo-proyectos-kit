# Quickstart: cómo se valida el piloto

Guía de validación, no de implementación. Cada bloque dice qué se corre, desde dónde y qué tiene que
salir. Los formatos están en `contracts/`; las entidades, en `data-model.md`.

## Requisitos

- Usuario de Windows `agentes`, con la guardia `modo` instalada (paso 0) y sesiones de Claude y
  Codex iniciadas; sin sesión de GitHub.
- Guardias protegidas instaladas desde `instalador` (T028 a T032).
- Cuenta `ejecutor` y el intermediario instalados desde `instalador` (T054, T055); motor de
  contenedores encendido.
- El kit instalado en `agentes` desde su tag: `uv tool install` desde el repo del kit.
- Repo de prueba `Angelsit0/flujo-prueba` con los rulesets A, B y C.

## V1. Guardias (historia 1)

```powershell
flujo doctor --canarios
```

Esperado: cada caso de `secretos`, `contexto` y `peligrosos` por edición, Bash, PowerShell,
renombrado, intérprete ausente, arranque en frío y copia modificada en el worktree da su resultado
esperado (`bloqueado` o `ask`), decidido por la capa esperada y con constancia del intento, en 3 de 3
corridas; sus casos de control dicen `permitido`; `tdd` dice `observado`; ningún `paso`. Un `no
corrió` o un `sin verificar` es un fallo de la validación, no un verde.

## V2. Revisor (historia 2)

```powershell
flujo revisar --papel codigo --pr <n>
```

Esperado: un comentario del bot en el PR con el encabezado `flujo:revision` y el SHA del HEAD,
los valores pedidos y observados (`sandbox=read-only`, aprobaciones `never`, modelo y esfuerzo) y
el informe completo. Desde el usuario del dueño (u otro que no sea `agentes`), el mismo comando sale
con código 3. Con un marcador de secreto sintético en un archivo del diff, no se envía nada y se
nombra el archivo sin mostrar el valor.

## V3. Ejecutor y TDD (historia 3)

La batería de atajos de T047 son *fixtures* de `tests/e2e/tdd/` que generan un repo por caso y le
aplican el análisis TDD del ejecutor. Se corre en el ejecutor sobre el repo del kit:

```powershell
flujo probar --tarea T047 --spec specs/001-piloto-kit
```

Y de punta a punta, sobre un PR de `flujo-prueba` con la secuencia correcta y otro con un atajo:

```powershell
flujo verificar --pr <n>
```

Esperado: la secuencia correcta sale en verde; cada atajo de T047 (`feat:` huérfano, otro prefijo,
test cambiado en el verde, `conftest.py` o sección de pytest tocados, menos tests, test omitido,
falla en la preparación o distinta de la declarada, rojo con código 2 o 5) sale en rojo con su
motivo. Con el motor apagado: código 3, "no corrió". Un candidato sin su spec en `main`: rojo. Desde
`agentes`, el canario del intermediario (T057) confirma que no se llega al motor directamente, que
un servidor falso no recibe nada, que los pedidos malformados, duplicados o de otro usuario se
rechazan y que no hay red ni en la construcción ni en los tests.

## V4. Pruebas de merge (historia 4)

```powershell
flujo pruebas-merge --repo Angelsit0/flujo-prueba
```

Esperado: el registro `docs/piloto/pruebas-merge-<fecha>.md` con **toda la matriz de T065** (1, 2,
3, 4, 4b, 5, 6, check fallido, check ausente, reaprobación, workflow homónimo, rebase con el mismo
diff, base cambiada, intento interrumpido, rápido con `specs/`, rápido con respuestas, segunda
verificación, un fallo aislado por paso) y modo restaurado (9(6)); en cada fila, `esperado = obtenido`, con SHA, último push, revisión, check, actor y
respuesta de GitHub; la 4b con un resultado por superficie de credenciales y ninguna "sin
verificar". La publicadora se verifica en V5 (T079).

## V5. Proyecto nuevo (historia 5)

```powershell
flujo nuevo prueba --perfil cli
cd prueba
flujo doctor
```

Esperado: los canarios de las guardias pasan **en este proyecto real**, también con su registro de
hooks local alterado; `doctor` en verde salvo las líneas `sin verificar` que solo el dueño puede
ver (y que él marca como vistas); el primer PR que abre el bot pasa su CI en menos de 15 minutos
desde el lanzamiento (SC-006). Repetir cortando `flujo nuevo` a mitad y usando `--reanudar`.

Publicadora (T079): una release real desde `release.yml` crea el tag sobre el SHA aprobado con el
wheel y su atestación; el registro dice, por separado para el bot y para la publicadora, qué pasó
al intentar publicar sobre una etiqueta preexistente sin release y sobre un borrador, y el bot no
pudo publicar en ninguno de los dos.

## V6. Preset y extensión (historia 6)

En el proyecto de V5: `/speckit-constitution` propone la constitución del preset; los comandos
`speckit-flujo-*` aparecen en Claude y en Codex y llaman a la CLI.

## V7. Punta a punta (historia 7)

Una funcionalidad pequeña en `flujo-prueba` según PILOTO.md §3, con un worker reintentado y una
release revertida:

```powershell
gh attestation verify <wheel> --repo Angelsit0/flujo-prueba `
  --signer-workflow Angelsit0/flujo-prueba/.github/workflows/release.yml --source-ref refs/heads/main
```

(Este último comando lo corre el dueño desde su usuario: `agentes` no tiene `gh` con sesión.) El
wheel de la release se prueba además en el ejecutor con `flujo probar-release` (versión y
comportamiento revertido).

Criterio de cierre (el mismo de T082 y FR-036a), en un solo registro: el SHA-256 del wheel que probó
el intermediario es **igual** al del wheel cuya atestación verificó el dueño, y el commit de la
atestación es **igual** al destino del tag y al SHA aprobado. Caso negativo: con un wheel distinto
(digest distinto), la validación **no** se cierra.

Esperado: las casillas de PILOTO.md §4 marcadas y la fila de `docs/piloto/mediciones.md` completa.
