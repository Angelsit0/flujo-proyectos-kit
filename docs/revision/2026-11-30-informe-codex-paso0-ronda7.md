# Revisión de Codex del paso 0 (ronda 7)

> Revisor: Codex `gpt-6.2-astra`, high, solo lectura. Fecha: 2026-11-30. Revisó el PR #3 en `9b50bc0`. Encontró que el bloque del README fallaba en PowerShell 5.1 porque `h` es un alias de `Get-History`, y un error de alcance en 8c.4. Corregido en el mismo PR #3, con un banco que ejecuta los bloques literales.

NO LISTO

**Corregiría el README antes de fusionar e instalar `9b50bc0`.** En Windows PowerShell 5.1, `h` es un alias predeterminado de `Get-History`. Los nombres ignoran mayúsculas y los alias tienen precedencia sobre las funciones. Por tanto, `H $env:ProgramFiles` intenta usar la ruta como identificador de historial y el bloque se detiene antes de A1. E3 probó `Get-ProblemasHerencia` y analizó la sintaxis del README, pero ninguna de esas pruebas ejecuta esa llamada. Hay además un segundo error reproducible por lectura en el paso 8c.4.

| # | Hallazgo de ronda 6 | Estado | Contraste con C y E |
|---|---|---|---|
| 1 | Identidad de la PEM y ACL final | **Resuelto** en los dos controles pedidos | El verificador calcula la huella sobre los mismos bytes que usa para firmar. El dueño exige `OK`, `instalador` coteja la huella antes de conceder lectura y `agentes` comprueba hash y ACE de su copia. E5 acredita la prueba de origen. El fallo posterior con `$k` se detalla abajo. |
| 2 | Herencia y enlaces antes de `Proteger -Todo` | **Parcial** | Ambas funciones examinan las ACE heredables, incluidas `InheritOnly`. E3 confirma la detección en el instalador. A4 busca enlaces antes del `icacls` recursivo y conserva la inspección posterior. El alias impide ejecutar el control de herencia del README. |
| 3 | Git sobre una copia residual | **Resuelto** | `Test-Protegido $repo` precede al primer Git del paso 2. La protección e inspección finales siguen después de `fetch`. |
| 4 | Recuperación y retirada de la marca | **Parcial** | Se comprueban ambos `icacls`, el inventario con ocultos y directorios, los cuatro hashes y la ausencia del destino en primera instalación. `Bien` omite validar `commit`, que sí exige `Test-Manifiesto`, y el destino se inspecciona después de modificarlo. |
| 5 | Resultado esperado y temporales | **Parcial** | E2 muestra los ocho resultados esperados y el temporal que quedó en el fallo persistente. Ambas aserciones están corregidas. La retirada de la marca en éxito sigue duplicada en el probador. |
| 6 | Permisos efectivos y webhook | **Parcial** | Se comparan exactamente los permisos de App, instalación y token. E5 termina en `OK`. Para el webhook, un 404 o una respuesta sin campo `url` producen la misma salida que una URL vacía confirmada. |
| 7 | Doble error y escritura de la marca | **Resuelto** | El error conserva ambos motivos e identifica el respaldo. Bajo el mutex, se escribe y cierra el temporal, se renombra en el mismo directorio y después empieza la activación. |
| 8 | Correlación de intentos y batería vacía | **Parcial** | E1 da 13/13 y E4 da 27/27 en ambas series y rechaza tres casos. Persisten dos formas de aceptar evidencia incompleta, detalladas abajo. |

**Hallazgos nuevos y correcciones**

| Severidad | Archivo | Problema, escenario y corrección |
|---|---|---|
| **Bloqueante** | `README.md`, A1 | El alias `h` impide iniciar el recorrido normal. Renombrar la función y sus dos llamadas, por ejemplo a `Get-ProblemasHerencia`, y comprobar la invocación literal del README en Windows PowerShell 5.1. |
| **Importante, antes de instalar** | `README.md`, 8c.4 | `$k` se define dentro de `& { … }`. En una consola nueva queda fuera de alcance cuando se invoca el verificador. Mover la invocación al mismo bloque, comprobar `$LASTEXITCODE` y supeditar la limpieza a su éxito. |
| **Importante** | `README.md`, 8c.2 y 8c.4 | El dueño ejecuta un verificador desde una ruta relativa sin identificar la copia aprobada. En el receptor, una ACL demasiado abierta se descubre después de escribir la PEM y el error deja allí el archivo. Usar el verificador del commit aprobado y crear desde `agentes` un archivo nuevo con dueño y ACL comprobados antes de escribir la clave. |
| **Importante en recuperación** | `README.md`, «Si una instalación quedó a medias» | Un destino dañado con un enlace puede recibir copias o cambios recursivos antes de que `Bien $d` lo rechace. Además, una marca mal formada que empiece por `(primera instalacion` selecciona el borrado. Adquirir el mismo mutex, exigir el literal exacto o una ruta de respaldo válida bajo `Program Files`, inspeccionar el destino antes de modificarlo y aplicar al manifiesto el mismo criterio de `commit` que el instalador. |
| **Menor, evidencia** | `probar-guardia.ps1` y `probar-con-claude.py` | `[int]$null` vale `0`, de modo que un `esperado` ausente puede pasar. Los mínimos tampoco detectan casos sustituidos por duplicados. En Claude, `ids` es un conjunto y fusiona dos intentos con el mismo ID. Validar presencia y tipo de `esperado`, identificar los casos requeridos y rechazar intentos coincidentes con ID ausente o repetido. |
| **Menor, evidencia** | `verificar-bot.py` | E5 no distingue qué respuesta produjo «URL de webhook: ninguna». Distinguir una URL vacía confirmada de una configuración indeterminada y exigir evidencia del significado del 404 antes de aceptarlo. |

**Límites.** La revisión fue estática, sin ejecutar ni modificar nada. E3 no ejercita A4 ante un enlace real. E2 sustituye las comprobaciones de ACL y no ejecuta el bloque manual de recuperación. Tampoco se aportan las ACL reales del traspaso, los JSONL completos ni `casos.json`. El punto 9 y el piloto siguen fuera del criterio de fusión. El cambio de veredicto se debe al fallo del bloque que el dueño debe ejecutar.