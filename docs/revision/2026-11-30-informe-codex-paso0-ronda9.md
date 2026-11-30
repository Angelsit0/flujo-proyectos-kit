# Revisión de Codex del paso 0 (ronda 9)

> Revisor: Codex `gpt-6.2-astra`, high, solo lectura. Fecha: 2026-11-30. Revisó el PR #3 en `0e2eadf`. Veredicto: **LISTO CON CAMBIOS**; los tres ajustes se aplicaron en el mismo PR #3, junto con la corrección de tipos en todas las comparaciones del manifiesto.

LISTO CON CAMBIOS

| Pedido de la ronda 8 | Estado en `0e2eadf` |
|---|---|
| Escritura de la PEM en 8c.4 | **Parcial.** `CreateNew` evita sobrescribir un archivo preexistente y E1 comprueba que conserva su contenido. El bloque cierra el archivo antes de revisar la ACL y vuelve a abrirlo por ruta para escribir. |
| Clave real en el banco | **Parcial.** Los negativos usan la clave ficticia y E1 confirma que se borró la carpeta temporal. Los dos positivos siguen entregando la PEM real al verificador de `SHA_RAMA`, el mismo argumento que el banco espera encontrar fuera de `main`. |
| Marca de primera instalación | **Parcial.** Se exige una sola línea `commit=` con 40 hexadecimales. E1 cubre coincidencia, discrepancia y ausencia. Falta validar el tipo del `commit` leído del manifiesto antes de autorizar el borrado. |
| Dueños y escritores | **Resuelto.** Tanto el README como `instalar.ps1` reservan los tres SIDs para el dueño efectivo y admiten `OWNER RIGHTS` únicamente en las ACE. |
| Campo `url` del webhook | **Resuelto para la distinción pedida.** Un 200 con `{}` o cuerpo vacío da problema. Una cadena vacía se acepta y una URL configurada da problema. E2 acredita el 404 observado. |
| Casos obligatorios | **Resuelto por nombre.** El probador exige los 27 nombres, conserva las validaciones anteriores y E2 muestra que renombrar uno produce salida 1. La correspondencia de cada nombre con su entrada depende de `casos.json`. |

**Antes de fusionar e instalar corregiría tres puntos.**

1. **8c.4.** La exclusividad termina en el primer `Dispose()`. Si un proceso con permiso para modificar esa carpeta sustituye el archivo, `SetLength(0)` y `Write` pueden actuar sobre otro objeto. El `catch` también borra por nombre y `$creado` solo acredita la creación inicial. Mantendría el mismo archivo abierto desde la creación hasta comprobar su ACL y escribir, y vincularía la limpieza al objeto creado. E1 prueba la preexistencia, pero no la sustitución posterior.
2. **Banco.** Fijar `0e2eadf` identifica el candidato que se ejecutó según B, pero su aprobación seguía pendiente. Además, el positivo de copia deja dos copias reales en `%TEMP%` hasta el `finally`. Usaría material ficticio también para probar el traspaso y reservaría la PEM real para una ejecución separada del verificador ya aprobado. La limpieza comprobada es una mejora efectiva.
3. **Recuperación.** En PowerShell, `$cm -ne $commitMarca` compara según el tipo del operando izquierdo. Si el JSON contiene `commit` con valor booleano `true`, el SHA no vacío se convierte a verdadero y la condición de rechazo resulta falsa. Antes del borrado recursivo exigiría que `$cm` sea una **cadena** de 40 hexadecimales y que coincida con la marca. Añadiría ese caso a E1 comprobando que se conservan destino y marca.

**Para después.** El webhook todavía acepta valores JSON como `false`, `0` o `[]` como URL vacía. Conviene aceptar explícitamente `""`. En el banco, los `ResourceWarning` de E1 justifican cerrar los archivos con `with` y matizar el «sin avisos» de E2. El README también quedó en «11 de 11», mientras E1 registra 14 escenarios y una comprobación adicional de limpieza.

**Límites.** Revisión estática de B–E. E1 simula la identidad, sustituye `Flujo-Proteger`, cambia el mutex y omite 8c.3. Quedan sin acreditar las ACL entre cuentas, la contención real y el rechazo de un enlace real. Sin `casos.json` ni los JSONL completos tampoco puedo auditar cada entrada o intento. El punto 9 y el piloto quedan fuera del criterio de fusión.