# Revisión de Codex del paso 0 (ronda 8)

> Revisor: Codex `gpt-6.2-astra`, high, solo lectura. Fecha: 2026-11-30. Revisó el PR #3 en `006feed`. Veredicto: **LISTO CON CAMBIOS**; los tres cambios pedidos antes de fusionar se aplicaron en el mismo PR #3.

LISTO CON CAMBIOS

El bloqueante de `9b50bc0` está resuelto. Antes de fusionar `006feed` e instalar, corregiría tres puntos concretos: la escritura de la PEM en 8c.4, el uso de la clave real en el banco y la validación de la marca que autoriza el borrado en recuperación. Ninguno exige adelantar el punto 9 ni el piloto.

| Hallazgo de la ronda 7 | Estado | Comprobación |
|---|---|---|
| 1. Identidad de la PEM y ACL final | **Resuelto** | Se firma con los mismos bytes cuya huella se imprime. Se coteja la huella antes de conceder lectura y se revisan dueño y ACL de la copia final. |
| 2. Herencia y enlaces antes de proteger | **Resuelto** | Las comprobaciones incluyen las ACE heredables `InheritOnly`. A4 busca enlaces antes de la operación recursiva. E1 alcanza A4, aunque no introduce un enlace real. |
| 3. Git sobre copia residual | **Resuelto** | `Test-Protegido $repo` sigue antes del primer Git del instalador. |
| 4. Recuperación y retirada de la marca | **Resuelto** para lo pedido | Se inspecciona el destino antes de modificarlo, se valida el `commit` del **manifiesto** y se comparan los cuatro archivos antes de retirar la marca. |
| 5. Resultado esperado y temporales | **Parcial** | E2 informa 8/8. Según A y el diff, sigue duplicada en el probador la retirada de la marca en éxito. |
| 6. Permisos efectivos y webhook | **Parcial** | Los tres mapas de permisos se comparan exactamente. Persiste la ambigüedad del cuerpo del webhook indicada en N6. |
| 7. Doble error y escritura de la marca | **Resuelto** | Se conservan ambos motivos. La marca temporal se cierra y renombra bajo el mutex antes de activar. |
| 8. Correlación de intentos y batería vacía | **Parcial** | Se rechazan series cortas e intentos coincidentes sin ID o con ID repetido. Sigue pendiente identificar los casos obligatorios. |
| N1. Alias `h` | **Resuelto** | La llamada ahora es `Flujo-Herencia`. No identifico otro choque predeterminado de PowerShell 5.1. `$h` es una variable y `& $ps` invoca una ruta. |
| N2. Alcance de `$k` | **Resuelto** | Definición, copia, verificación y lectura de `$LASTEXITCODE` quedan en el mismo bloque. No veo otra dependencia de una variable local después de salir de su bloque. |
| N3. Procedencia del verificador y ACL antes de escribir | **Parcial** | Con el SHA indicado se descarga el verificador correcto. Se comprueban ambas carpetas antes de copiar, pero la ACL del archivo se examina cuando ya contiene la PEM. |
| N4. Enlaces, marca parecida, `commit` y mutex | **Resuelto** para lo pedido | Se toma el mismo mutex, se exige una sola línea `respaldo=`, se compara el valor completo tras `Trim()` y se restringe la ruta del respaldo. |
| N5. `esperado`, duplicados e IDs | **Parcial** | Se validan el entero, la exclusividad de `entrada`/`texto`, los nombres únicos y los IDs. Sustituir un caso obligatorio por otro con nombre nuevo aún puede satisfacer los mínimos. |
| N6. Evidencia del webhook | **Parcial** | E3 acredita el 404 observado en esta App. `config.get("url")` todavía clasifica `{}` o un cuerpo vacío como «SIN URL (200)». Debe distinguir campo ausente de URL explícitamente vacía. |

**Hallazgos que condicionan el veredicto**

- **Importante, 8c.4.** Entre `Test-Path` y `Copy-Item` otra ejecución puede crear el destino. El `catch` borra cualquier archivo que encuentre en `$k`, incluso si lo creó la otra ejecución. Crear el archivo vacío de forma exclusiva, verificar su dueño y ACL antes del primer byte y limpiar únicamente la copia creada por esa ejecución cierra ambas brechas.
- **Importante, banco y clave real.** E1 identifica `SHA_RAMA` como `9b50bc0`. El banco entrega la PEM real al verificador descargado de ese commit fuera de `main` y deja varias copias en `%TEMP%` hasta el final. Una excepción o un *timeout* omite la limpieza, y el código ignora el resultado de `rmdir`. El «11/11» tampoco acredita el borrado. Usaría una clave de prueba para los escenarios de copia y reservaría la PEM real para un verificador aprobado, con limpieza comprobada en `finally`. E3 sí aporta una ejecución separada del verificador de `006feed`.
- **Importante, recuperación de primera instalación.** El propio caso positivo de E1 escribe `commit=x` y comprueba que el bloque borra el destino. `Flujo-Valida` comprueba el commit del respaldo, pero esta rama de borrado solo consulta `respaldo=`. Exigiría un `commit=` válido en la marca de primera instalación y, si existe el manifiesto del destino, que coincida antes de borrar. La reversión manual mediante una ruta de respaldo puede conservar su formato documentado.

**OWNER RIGHTS.** Es correcto aceptar `S-1-3-4` como titular de una **ACE** cuando se ha verificado el dueño efectivo del objeto. Así funciona 8c.4, que exige `$yo` como dueño. En instalación y recuperación, `$ok` y `$CONFIABLES` también se usan para validar el campo **dueño**. Separaría los tres SIDs de dueños admitidos de los SIDs permitidos en ACE. Esta precisión, por sí sola, no cambia el veredicto.

**Límites.** Revisión estática del material aportado. E1 sustituye **todo** `Flujo-Proteger`, incluidos `/setowner` y `/reset`, admite el SID del probador, cambia el mutex y usa `-NoProfile`. La instalación de prueba llega a un `-SoloVerificar` que falla intencionadamente. Omite la creación de la cuenta y el paso 8c.3, y simula el perfil receptor sin cambiar de identidad. Por eso quedan sin acreditar las ACL reales entre cuentas, la contención del mutex y el rechazo de un enlace real. Tampoco se aportan `casos.json` ni los JSONL completos para auditar independientemente E2 y E4.