# Revisión de Codex del paso 0 (ronda 11)

> Revisor: Codex `gpt-6.2-astra`, high, solo lectura. Fecha: 2026-11-30. Revisó el PR #3 en `baa76cd`. Veredicto: **LISTO CON CAMBIOS** (la limpieza de 8c.4 no debe borrar por ruta). Corregido en el mismo PR #3.

LISTO CON CAMBIOS

| Pedido de la ronda 10 | Estado en `baa76cd` |
|---|---|
| Ligar la limpieza de 8c.4 al archivo creado | **Parcial. Sigue condicionando la fusión y la instalación.** `SetLength(0)` actúa sobre el archivo propio. Después de `Dispose()`, el borrado vuelve a depender de `$k`. |
| Exigir texto para `agentes` en 8c.3 | **Resuelto en código.** Se exige `[string]` y se compara con el SID local mediante `-cne` antes de crear la bandeja. |
| Rechazar SHA en mayúsculas | **Resuelto en código** en la entrada del README, en `instalar.ps1` y en las dos comprobaciones del caso 2 de recuperación. |
| Cerrar los archivos del sustituto | **Resuelto.** Ambas lecturas usan `with open(...)`. |
| Corregir los conteos | **Resuelto.** E1 enumera 17 escenarios, incluidas siete recuperaciones negativas, y comprueba aparte la limpieza del banco. |

**Hallazgo que mantiene el veredicto.** Un archivo ajeno vacío también cumple `$i.Length -eq 0`. Además, `Get-Item` y `Remove-Item` son operaciones separadas. Aunque la consulta vea la copia propia vacía, al borrar puede haber en esa ruta otro archivo, incluso con contenido. La corrección mínima antes de fusionar e instalar es vaciar mediante `$fs`, informar si falla el vaciado y, tras cerrar, conservar la ruta para revisión manual. El `catch { }` actual oculta ese fallo y puede presentar como ajena la propia PEM todavía con contenido.

**Archivo abierto y verificación.** `FileShare.Read` permite una segunda lectura compatible con la escritura ya abierta y mantiene bloqueadas las aperturas ordinarias para escritura o borrado del archivo. La ACL sigue controlando quién puede leerlo. `Flush()`, `Position = 0` y `ComputeHash($fs)` comprueban los bytes del mismo objeto. El perfil limpio de E1 confirma que el sustituto Python pudo leer la PEM por ruta con `$fs` abierto.

**Mejora posterior del banco.** El nuevo caso induce el rechazo, pero su aserción solo exige un código de error, la ausencia de `$k` y el mensaje de limpieza. Un fallo de descarga después de copiar también podría satisfacerla. Exigir el mensaje de rechazo del sustituto acreditaría la causa concreta. E1 tampoco ensaya una sustitución posterior al cierre.

**Límites.** La revisión es estática. E1 usa una PEM ficticia y un sustituto. E2 y E3 cubren otras baterías. Este material no acredita el verificador real dentro de 8c.4 con el archivo abierto, el traspaso entre cuentas reales, la contención del mutex ni el rechazo de un enlace real. Sin `casos.json` ni los JSONL completos, tampoco permite auditar cada intento de la guardia. El punto 9 y el piloto quedan fuera del criterio de fusión.