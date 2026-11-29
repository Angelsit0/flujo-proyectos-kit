# Encargo de revisión independiente del diseño del kit

> Para un revisor que **no** participó en el diseño (otra cuenta de Claude con Opus 5.5 y esfuerzo `max`, y luego Codex). **Solo lectura:** no edites ningún archivo del repo. Tu única salida es el informe descrito abajo.

## Qué revisar

El diseño completo de **flujo-proyectos-kit**, un kit general para crear proyectos de producción con agentes (Claude Code + Codex, orquestados en Orca). Todavía no hay código del kit: se revisa el **plan**.

Lee en este orden:

1. `README.md`
2. `docs/FLUJO.md`: el flujo, de la idea a producción.
3. `docs/DISENO-KIT.md`: el plano del kit (estructura, guardias, agentes, configuración).
4. `docs/ARQUITECTURAS.md`: arquitecturas y stacks por tipo de proyecto.
5. `docs/HERRAMIENTAS.md`: catálogo de herramientas con veredictos.
6. `docs/ORCA.md`: cómo se orquesta.
7. `docs/PREPARACION.md`: decisiones pendientes.
8. `docs/investigacion/2026-11-27-hallazgos.md`: la evidencia.

## Qué buscar

1. **Huecos:** ¿falta alguna fase, control o rol para llegar a producción con seguridad (por ejemplo, migraciones de datos, privacidad, costos, licencias, accesibilidad, internacionalización, recuperación ante desastres)?
2. **Contradicciones** entre documentos, o entre un documento y su evidencia.
3. **Afirmaciones débiles:** ¿algo se presenta como seguro sin evidencia suficiente? ¿Algún dato está desactualizado? Usa Context7 y la búsqueda web para verificar lo dudoso.
4. **Sobreingeniería:** ¿qué sobra o es demasiado pesado para un equipo de una o dos personas?
5. **Seguridad:** ¿qué ataque o fallo no cubre el plan (agentes, cadena de suministro, secretos, CI, despliegue)?
6. **Escalabilidad:** ¿las arquitecturas por defecto aguantan si el proyecto crece?
7. **Herramientas:** ¿hay una opción claramente mejor que alguna de las elegidas, o alguna elegida es riesgosa?
8. **Usabilidad del flujo:** ¿una persona que no es experta puede seguirlo? ¿Dónde se va a trabar?

## Formato del informe

Escribe un solo informe en Markdown con:

- **Veredicto general** en 3-5 líneas.
- **Hallazgos**, ordenados del más grave al menos grave. Cada uno con:
  - **Gravedad:** crítico / importante / menor.
  - **Documento y sección.**
  - **El problema**, en una o dos frases.
  - **La evidencia** (enlace o razonamiento).
  - **La propuesta concreta.**
- **Lo que está bien** y no debería cambiar (breve).
- **Preguntas para el autor**, si las hay.

Escribe en español, claro y sin relleno. No reescribas los documentos: solo propón cambios.
