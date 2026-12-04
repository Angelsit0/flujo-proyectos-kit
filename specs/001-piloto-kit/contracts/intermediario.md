# Contrato: intermediario del ejecutor

## Canal

- Tubería con nombre `\\.\pipe\flujo-ejecutor`, **solo local** (`PIPE_REJECT_REMOTE_CLIENTS`).
- La crea el servicio con `FILE_FLAG_FIRST_PIPE_INSTANCE`: si ya existe una tubería con ese nombre
  (alguien la ocupó antes), el servicio no arranca y lo registra.
- DACL exacta: `ejecutor` (el servicio) = control total; `agentes` = `FILE_GENERIC_READ |
  FILE_GENERIC_WRITE` **sin** `FILE_CREATE_PIPE_INSTANCE` (puede conectarse, escribir el pedido y
  leer la respuesta, pero no crear instancias); nadie más.
- **Autenticación en los dos extremos**:
  - el servidor lee el SID del proceso cliente (`GetNamedPipeClientProcessId` + token) y rechaza
    todo lo que no sea `agentes`;
  - el cliente lee el SID del proceso servidor (`GetNamedPipeServerProcessId` + token) y **no envía
    nada** si no es `ejecutor`.
- Una ejecución a la vez; los pedidos que llegan mientras tanto esperan en una cola de tamaño fijo
  o se rechazan con `ocupado`. Tiempo máximo por pedido y bytes máximos por pedido, fijos en la
  configuración del servicio.
- El servicio, su intérprete y su configuración viven en una carpeta que `agentes` no puede
  modificar.

## Pedido (cliente → intermediario)

Un objeto JSON en una línea, codificado en UTF-8, con **exactamente** estos campos:

```json
{
  "version": 1,
  "repo": "Angelsit0/flujo-prueba",
  "sha": "<40 hex>",
  "papel": "probar",
  "spec": "specs/003-registro",
  "spec_tree": "<40 hex>",
  "rapido": null,
  "tarea": "T013",
  "intento": 1,
  "bundle": "<git bundle en base64>"
}
```

Reglas: `repo` dentro de la lista permitida; `papel` en `probar` | `verificar`; `spec` con forma
`specs/\d{3}-[a-z0-9-]+` y `spec_tree` de 40 hexadecimales y `rapido` en `null`, **o** `spec` y
`spec_tree` en `null` y `rapido` con la declaración del carril rápido (mismo bloque JSON que el
comentario `flujo:rapido`, con `base_sha`, `head_sha`, `tipo_de_cambio`, las cuatro respuestas y
`evidencia_tipo`; `head_sha` igual a `sha`);
`tarea` con forma `T\d{3,}` o `rapido`; `intento` ≥ 1; `bundle` por debajo del tope. Un campo de
más, de menos o fuera de forma → respuesta `rechazado` y nada se ejecuta.

**Pedido de release** (FR-036a; lo arma `flujo probar-release --repo <r> --tag <t> --activo
<a>`), con exactamente estos campos:

```json
{ "version": 1, "repo": "Angelsit0/flujo-prueba", "papel": "probar-release",
  "tag": "v0.1.4", "activo": "<nombre del .whl>", "intento": 1 }
```

Su identificador de ejecución es `<repo>/release/<tag>/probar-release-<intento>`. La evidencia
registra el tag, el commit al que apunta, el activo y su SHA-256.

El intermediario descarga el activo de la release él mismo, registra su SHA-256, y entrega esos
mismos bytes a un contenedor que nace sin red, que instala el wheel y corre la prueba de humo y la
comprobación de versión del perfil. No acepta bytes del cliente.

**Nunca** aparecen en el pedido: imagen, volúmenes, red, capacidades, variables de entorno,
comandos o rutas del host.

## Respuesta (intermediario → cliente)

```json
{
  "estado": "verde | rojo | no-corrio | rechazado | ocupado",
  "motivo": "<texto>",
  "id": "Angelsit0/flujo-prueba/<sha>/verificar-T013-1",
  "evidencia": "C:\\ProgramData\\flujo-ejecutor\\evidencia\\<id>\\",
  "digest": "<sha256 de los bytes finales de evidencia.json>"
}
```

`id` identifica la **ejecución completa**: `<repo>/<sha>/<papel>-<tarea>-<intento>` o, en
`probar-release`, `<repo>/release/<tag>/probar-release-<intento>`. El `digest` se calcula sobre los
bytes finales de `evidencia.json` **después** de escribirlo, y se guarda **fuera** de ese archivo
(en la respuesta, en `evidencia.json.sha256` junto a él y en el encabezado del comentario del PR).
Servicio, lanzador y check lo verifican por separado recalculándolo sobre los mismos bytes.

`no-corrio` si el motor no responde, la imagen fijada no existe, no hay base de vulnerabilidades o
el contenedor no terminó a tiempo.

## Ejecución (fija, no la elige el cliente)

1. **Reserva** el identificador de la variante (`<repo>/<sha>/<papel>-<tarea>-<intento>`, o
   `<repo>/release/<tag>/probar-release-<intento>`) creando su carpeta de forma exclusiva; si ya
   existe, `rechazado` (un reintento usa `intento + 1`). `probar-release` salta los pasos 2 a 4 y
   hace los suyos (sección "Pedido de release").
2. **Puerta 1**:
   - si `spec` no es `null`: con una consulta propia a GitHub (repo público, sin credenciales),
     comprueba que la carpeta `spec` existe en `main` con el identificador `spec_tree` y, en la fase
     4, que el candidato desciende de un commit de `main` que la contiene y que el candidato no
     cambia nada bajo `specs/`. Si no, `rojo` con el motivo;
   - si `spec` es `null`: en un contenedor sin red, sobre el diff completo del candidato contra su
     base (las dos rutas de cada renombrado), primero rechaza todo cambio bajo `specs/` (reservado
     al carril de spec), después rechaza una declaración `rapido` incompleta, con alguna respuesta
     que exija spec, sin los campos que aporta el coordinador para su tipo (FR-052a), o cuyo
     `base_sha` no es el `merge-base` del candidato con `main` (consultado a GitHub), y después aplica la clasificación por rutas del carril rápido de la instalación
     protegida; si no lo admite, `rojo` con el motivo, **antes** de ejecutar nada del candidato. La
     declaración queda en la evidencia.
     Mientras esa clasificación no esté instalada, todo pedido sin spec es `rechazado`.
3. **Fase de descarga (con red, sin el candidato)**: un contenedor recibe **solo** `pyproject.toml` y
   `uv.lock` extraídos del bundle por un paso que no ejecuta nada (en un contenedor sin red), y
   descarga los artefactos del lockfile **sin construir desde fuentes** (`--no-build`; un paquete sin
   rueda es `rojo` con el motivo) a una caché en un volumen efímero del motor, más la base de datos
   de OSV-Scanner para uso sin conexión. Nada de lo descargado se importa ni se ejecuta en esta
   fase.
4. **Fase de ejecución (contenedor que nace con `--network none`)**: imagen fijada por ID, usuario no
   root, `--cap-drop ALL`, `--security-opt no-new-privileges`, raíz de solo lectura con un `tmpfs` de
   trabajo, límites de memoria, CPU y procesos, sin volúmenes del host ni socket del motor; monta la
   caché de la fase 3 de solo lectura. Recibe el bundle por stdin; **dentro**: clona, comprueba que
   `HEAD` es `sha`, instala sin conexión y corre:
   - `probar`: pytest;
   - `verificar`: la **lista fija de pasos** de la lógica protegida, en orden: (1) en el carril de
     código, TDD desde el historial (research R7); en el carril rápido, **evidencia del tipo**
     (FR-052a: par `test:` → `fix:` para `error`; humo en la base y en el HEAD para `texto`;
     arranque con la configuración nueva; notas presentes para `dependencia`; los tests de
     `cobertura` en verde para `test-inestable`; y, en el repo del kit, el recorrido TDD si el rápido
     toca producción en **cualquier commit** desde la base); (2) pytest; (3) Ruff; (4) mypy; (5) `uv lock --check`; (6) Gitleaks;
     (7) OSV-Scanner v2 sin conexión; (8) prueba de humo del perfil. Ruff y mypy reciben por línea de comandos la configuración
     mínima protegida del perfil (el candidato puede agregar reglas, no quitarlas). La evidencia
     trae un resultado por cada paso; un paso ausente, omitido o sin resultado la vuelve roja.
5. **Extracción**: copia fuera solo la lista fija de artefactos (`evidencia.json`, salidas de
   texto, JUnit XML), comprueba que cada ruta resuelta queda dentro de la carpeta reservada, aplica
   la lista de campos permitidos y pasa Gitleaks sobre la evidencia. Borra los contenedores y el
   volumen efímero.

## Evidencia

Una carpeta por ejecución, escrita solo por `ejecutor` y legible por `agentes`, con
`evidencia.json` (data-model.md) y las salidas recortadas. Nunca se reescribe.
