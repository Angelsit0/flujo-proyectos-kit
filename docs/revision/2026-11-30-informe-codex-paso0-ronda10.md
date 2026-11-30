# Revisión de Codex del paso 0 (ronda 10)

> Revisor: Codex `gpt-6.2-astra`, high, solo lectura. Fecha: 2026-11-30. Revisó el PR #3 en `518a45e`. Veredicto: **LISTO CON CAMBIOS** (la limpieza de 8c.4 por ruta). Corregido en el mismo PR #3.

LISTO CON CAMBIOS

| Pedido de la ronda 9 | Estado en `518a45e` |
|---|---|
| 8c.4, escribir y limpiar el mismo archivo | **Parcial.** `CreateNew`, `Write, ReadPermissions` y `FileShare.None` permiten comprobar dueño y ACL con `$fs.GetAccessControl()` y escribir por el mismo `FileStream`. E1 confirma la copia byte por byte. El borrado posterior sigue ligado a la ruta. |
| Banco sin clave real | **Resuelto.** Todos los escenarios usan la PEM ficticia. E2 registra por separado la ejecución del verificador real con la clave real. |
| Recuperación con `commit` de tipo texto | **Resuelto.** El caso 2 exige una cadena de 40 hexadecimales e igualdad ordinal con la marca. E1 comprueba que `commit: true` conserva tanto el destino como la marca. |
| Webhook con `false`, `0` o `[]` | **Resuelto en código.** En una respuesta 200 solo `""` se acepta como URL vacía. E2 documenta el camino 404. |
| `ResourceWarning` y recuento | **Parcial, menor.** Los ayudantes usan `with`, pero el sustituto generado conserva dos `open(...).read()` sin cierre explícito. E1 sí suma 16 escenarios más limpieza. El README cuenta seis recuperaciones negativas y E1 muestra siete. |

**Lo que cambia el veredicto es la limpieza de 8c.4.** Una vez cerrado `$fs`, un fallo de huella, ACL, descarga o verificación llega a `Remove-Item $k`. `$creado` acredita la creación inicial, pero el nombre puede corresponder entonces a otro archivo. Incluso si el fallo ocurre con el flujo abierto, `SetLength(0)` solo vincula el truncado al objeto. E1 cubre un archivo ajeno *preexistente* y deja sin probar la sustitución *posterior*. Antes de fusionar e instalar, condicionaría la eliminación a la identidad del archivo creado. Si esa identidad ya no puede garantizarse, el bloque debe conservar la ruta y avisar.

**Otros hallazgos que no cambian el veredicto:**

- **Manifiesto.** Los validadores comprueban el tipo de `kit`, `commit`, `exento` y cada hash. Queda fuera `agentes`, que 8c.3 compara mediante `$sidAg -ne $man.agentes` sin exigir texto. El SID local está a la izquierda, así que `true` no reproduce el fallo de la ronda 9. Además, la entrada del instalador admite un SHA en mayúsculas con `-notmatch`, pero el nuevo validador lo rechaza con `-cnotmatch`. Conviene aplicar la misma regla desde la entrada.
- **Sustituto.** Buscar dos fragmentos de texto acredita una descarga reconocible. Un verificador roto también podría contenerlos. E2 cubre la autenticación real por separado. Lo que falta en E1 es un rechazo del verificador *después* de copiar la PEM, precisamente el camino de limpieza pendiente.

**Límites.** Revisión estática de C–E. El material no acredita 8c.3 entre cuentas reales, la contención del mutex ni el rechazo de un enlace real. Sin `casos.json` ni los JSONL completos tampoco puedo auditar cada intento de la guardia. El punto 9 y el piloto quedan fuera del criterio de fusión.