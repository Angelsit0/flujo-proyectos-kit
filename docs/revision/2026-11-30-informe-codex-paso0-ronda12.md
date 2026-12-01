# Revisión de Codex del paso 0 (ronda 12)

> Revisor: Codex `gpt-6.2-astra`, high, solo lectura. Fecha: 2026-11-30. Revisó el PR #3 en `7650a57`. **Veredicto: LISTO para fusionar e instalar.** La mejora de redacción que sugiere se aplicó en el mismo PR #3.

**LISTO para fusionar el PR #3 en `7650a57` y proceder a la instalación según el README.**

| Pedido de la ronda 11 | Estado en `7650a57` |
|---|---|
| Vaciar la copia propia, informar si falla y dejar la ruta para revisión manual | **Resuelto.** 8c.4 ejecuta `SetLength(0)` y `Flush()` sobre el mismo `$fs` que creó y escribió la PEM. Si cualquiera falla, registra el fallo y, tras cerrar, advierte que la clave puede seguir ahí. Después de `Dispose()` el bloque conserva `$k` para revisión manual. Se eliminó el borrado automático que podía alcanzar un archivo ajeno. |
| Exigir la causa concreta del rechazo en el banco | **Resuelto.** El escenario exige salida de error, la PEM presente con cero bytes, `quedo VACIA`, el rechazo explícito del sustituto y `El verificador no termino en OK`. Un fallo de descarga por sí solo ya no satisface la prueba. |

**Hallazgos nuevos.** La corrección de `Read` usa `PROY`, el mismo directorio con el que se inicia Claude, y conserva la comparación con la ruta completa de `hola.txt`. E3 informa 13 de 13. Como mejora posterior, cambiaría «bórrala a mano YA» por «revisa de inmediato qué archivo ocupa esa ruta antes de borrarlo». La cautela sobre la identidad del archivo después del cierre también vale si falló el vaciado. **Esta mejora de redacción no cambia el veredicto.**

**Límites.** La revisión fue estática. E1 informa 17 escenarios sin fallos en `b97eef0`, con bloques declarados idénticos, PEM ficticia y verificador sustituto. Quedan sin comprobar el aviso ante un fallo real de vaciado y el traspaso entre cuentas reales con el verificador real. Sin los JSONL completos tampoco pude auditar cada intento de E3. El punto 9 y el piloto quedan fuera del criterio de fusión.