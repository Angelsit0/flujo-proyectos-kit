# Informe de revisión de Codex (gpt-6.2-astra, high, solo lectura)

> Generado el 2026-11-28 con `codex exec -s read-only`. Los documentos se le pasaron en el mensaje porque el sandbox de Windows bloqueó la lectura por shell.

**Veredicto general.** Aprobaría un piloto limitado al perfil CLI. Aplazaría el uso del kit en repositorios de producción hasta demostrar que sus controles funcionan desde Orca hasta GitHub.  
**Balance.** 3 hallazgos críticos, 13 importantes y 2 menores.  
**1. Permisos efectivos.** Orca ya lanzó un worker en modo YOLO. En Codex 0.172.0, poner `read-only` en el TOML del subagente revisor no corrige los permisos de la sesión que lo lanzó.  
**2. Aprobación del merge.** La puerta de Orca, el `CODEOWNERS` y la revisión de Codex pueden estar presentes sin que GitHub impida fusionar un commit que la persona nunca aprobó.  
**3. Ejecución del contenido revisado.** El diseño pide al revisor ejecutar pruebas y escáneres del cambio, pero deja sin definir dónde se ejecuta ese código y a qué credenciales, herramientas y datos puede acceder.

Revisión del diseño suministrado a **28 de noviembre de 2026**. Tomé el lanzamiento en YOLO y el catálogo de modelos como observaciones aportadas por el coordinador. Contrasté las afirmaciones dudosas con documentación primaria y, para la herencia de permisos, con el código de la versión exacta. Context7 no estaba disponible y el entorno bloqueó la lectura local de la guía `openai-docs`. No ejecuté workers ni canarios, ni creé o modifiqué archivos.

## Hallazgos

### 1. El perfil de seguridad debe imponerse al lanzar cada worker

**Crítico · `ORCA.md` §§2, 4 y 6 · `DISENO-KIT.md` §§5, 7 y 8 · `FLUJO.md` §5.2.** El ejemplo de revisión usa `--worktree current` y `--effort high`, pero ninguno de esos parámetros impone solo lectura. La configuración de proyecto propuesta permite escribir en el workspace. El lanzamiento en YOLO comunicado por el coordinador demuestra que la discrepancia ocurre en la ruta real.

**Evidencia.** En Codex 0.172.0, el rol puede cambiar modelo, esfuerzo e instrucciones y desactivar ciertas capacidades. `sandbox_mode` y `approval_policy` quedan bajo la autoridad de la sesión padre. Además, la garantía de aislamiento de Claude tiene una limitación decisiva para este kit de Windows. Anthropic indica que su sandbox de shell funciona en WSL2, Linux y macOS, y que en Windows nativo los comandos corren sin ese aislamiento. [Implementación de roles de Codex 0.172.0](https://github.com/openai/codex/blob/rust-v0.172.0/codex-rs/core/src/agent/role.rs) · [Sandbox de Claude Code](https://code.claude.com/docs/en/sandboxing)

**Propuesta.** Lanzar al revisor como sesión raíz independiente con sandbox `read-only`, aprobaciones `never`, sin credenciales de escritura ni conectores con efectos. Fijar al escritor `workspace-write` sobre su worktree y definir aparte quién puede autorizar una ampliación. Hacer que el lanzador rechace YOLO y cualquier perfil que no pueda comprobar. El criterio de aceptación debe cubrir el despacho real de Orca, un reintento y un cambio de cuenta. Para Claude en Windows, comprobar si el proceso corre dentro de WSL2 o de un contenedor con el aislamiento exigido. Un canario de `doctor` ejecutado por otra ruta no acredita al worker.

### 2. Las dos puertas carecen de una cadena de aprobación exigible

**Crítico · `ORCA.md` §4 · `FLUJO.md` §§2, 4 y 6 · `DISENO-KIT.md` §§2 y 4.2.** En el ejemplo, la puerta 1 referencia `<impl>` antes de crear la tarea. La puerta 2 pregunta por el número del PR sin identificar el commit. El workflow estándar de Spec Kit decide sobre spec y plan. Ninguna de esas dos decisiones protege por sí sola el merge en GitHub.

**Evidencia.** GitHub exige configurar protección de rama o un *ruleset* para hacer obligatorios los checks y la revisión de propietarios. Además, el autor de un PR no puede aprobar su propio PR. Si el coordinador usa el `gh` de la única persona del equipo, exigir su aprobación como autora bloquea el flujo legítimo. La revisión automática de Codex también requiere activación independiente. [Workflow de Spec Kit v1.4.4](https://github.com/github/spec-kit/blob/v1.4.4/workflows/speckit/workflow.yml) · [CODEOWNERS](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners) · [Aprobaciones de PR](https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/approving-a-pull-request-with-required-reviews)

**Propuesta.** Crear primero la tarea bloqueada. Vincular la puerta 1 a la versión de spec, plan y contratos aprobados. Vincular la puerta 2 a repositorio, PR y SHA exacto. Exigir en GitHub los checks de una fuente autorizada, invalidar aprobaciones obsoletas e impedir el push directo de los workers. Para una sola persona, una opción realizable es que una identidad de automatización de permisos limitados abra el PR y la persona lo apruebe con su propia cuenta. El piloto debe demostrar que un rechazo, una puerta pendiente y un commit posterior impiden avanzar.

### 3. El revisor puede ejecutar código del PR con capacidades ajenas a la revisión

**Crítico · `DISENO-KIT.md` §§4.2, 5 y 8 · `ORCA.md` §4, paso 7 · `FLUJO.md` fases 5 y 6.** La skill `verificar` levanta la aplicación, ejecuta pruebas y escribe evidencias. El revisor también podría cargar configuración, hooks o MCP del proyecto. Darle solo lectura sobre Git sigue dejando abierta la cuestión de qué puede leer, ejecutar o enviar.

**Evidencia.** Un test, un script de arranque o una configuración de herramientas forman parte del código sometido a revisión. Leer las reglas desde la rama base protege solo una parte de la ejecución. Codex documenta que los MCP definidos por proyectos confiables pueden ejecutar comandos fuera de su sandbox. En CI, GitHub distingue expresamente entre ejecutar código de un PR y operar en un contexto privilegiado. [Codex en modo no interactivo](https://developers.openai.com/codex/noninteractive) · [Uso seguro de GitHub Actions](https://docs.github.com/en/actions/reference/security/secure-use)

**Propuesta.** Separar tres identidades. Un ejecutor desechable prueba el SHA candidato con datos sintéticos y guarda artefactos. El revisor lee el diff y esos resultados con configuración de confianza externa al PR. Un trabajo protegido publica o despliega el artefacto aprobado. Reservar para este último las credenciales de despliegue. Extender la protección humana a `CODEOWNERS`, workflows, scripts invocados por los checks, guardias y plantillas que generan esas piezas.

### 4. Las guardias de Claude y Codex prometen una equivalencia que sus protocolos no ofrecen

**Importante · `DISENO-KIT.md` §§1, 4 y 7.3 · `investigacion` §§9 y 11.** La tabla marca controles de Codex como operativos aunque la única prueba aportada de `apply_patch` fue simulada. El canario de Claude permitió la escritura en la primera de cuatro corridas. Además, la guardia `contexto` y la salida tras dos bloqueos dependen de poder pedir confirmación.

**Evidencia.** Codex admite `deny` en `PreToolUse`. Su documentación indica que `permissionDecision: "ask"` en ese evento se interpreta como resultado no soportado, se informa el fallo y la llamada continúa. Los hooks nuevos o modificados pueden quedar omitidos hasta confiar en su definición exacta. Las escrituras por shell o MCP tampoco llegan como `apply_patch`. [Contrato de hooks y confianza](https://developers.openai.com/codex/hooks)

**Propuesta.** Compartir la lógica de decisión y mantener un adaptador por agente y evento. Ante una acción protegida, devolver una denegación soportada y tramitar la autorización humana por un canal independiente. Probar en Windows cada ruta habilitada con datos ficticios, incluyendo parche, shell, MCP, renombrado y arranque en frío. Registrar qué capa produjo el bloqueo. Si el sandbox denegó el canario antes del hook, el resultado acredita el sandbox. Los controles de secretos y permisos deben estar activos desde el primer uso.

### 5. El estado TDD y su evidencia son modificables por quien debe demostrar el resultado

**Importante · `DISENO-KIT.md` §§4.1–4.2 y 5 · `FLUJO.md` fase 5 · `ORCA.md` §2.** La fase, las puertas y la ruta de evidencia viven en `.flujo/estado.json`. El diseño no especifica quién puede escribirlos, cómo se vinculan a los árboles probados ni cómo se recupera un despacho interrumpido. En refactor se permite cambiar tanto código como tests.

**Evidencia.** La existencia de `T007-rojo.txt` no acredita que falló la aserción esperada. También puede fallar la instalación o tratarse de una salida de otra revisión. Dos worktrees tienen estados locales distintos. El mismo worker figura a cargo de rojo y verde en Orca, aunque el flujo fundamenta la garantía en separar al escritor de tests del implementador.

**Propuesta.** Hacer que un ejecutor controlado registre tarea, intento, SHA o huella de los árboles, comando, aserción esperada y resultado. Comprobar el test nuevo sobre la base y sobre el candidato. Autorizar cambios de tests durante refactor con revisión explícita si reducen cobertura de comportamiento. Para el piloto bastan transiciones atómicas por tarea y un registro fuera del alcance del escritor. Probar además que cancelar y reintentar una tarea no reutiliza evidencia anterior.

### 6. El rollback de aplicación deja sin resolver los datos y los efectos externos

**Importante · `FLUJO.md` fase 6 · `ARQUITECTURAS.md` §§1.5–1.7 y 2.6 · `DISENO-KIT.md` §4.2.** El kit incluye migraciones versionadas, backups y pruebas diferenciales. Falta el procedimiento para volver a una versión anterior después de cambiar el esquema, aceptar escrituras nuevas o producir un efecto externo.

**Evidencia.** Restaurar una copia anterior puede perder operaciones posteriores al backup. Volver a la imagen anterior puede dejarla frente a un esquema incompatible. Una prueba diferencial de entradas y salidas tampoco mide bloqueo de tablas ni duración de recuperación.

**Propuesta.** Para cambios de datos, exigir compatibilidad entre las dos versiones que convivirán, migración gradual, *backfill* reanudable y retirada posterior del esquema antiguo. Promover por digest la misma imagen probada en staging. Fijar por proyecto pérdida máxima de datos admisible y tiempo máximo de recuperación. Ensayar con volumen representativo la restauración, la recuperación de claves y la conciliación de escrituras posteriores. Definir cuándo continuar hacia delante es la recuperación más segura. [Recuperación a un punto en el tiempo en PostgreSQL](https://www.postgresql.org/docs/current/continuous-archiving.html)

### 7. La privacidad empieza después del primer uso potencial de datos reales

**Importante · `FLUJO.md` fases 1.5, 2 y 5 · `DISENO-KIT.md` §§4.2 y 8.2 · `ORCA.md` §3.** El spike prescribe «datos reales» antes del modelo de amenazas. Después se guardan comandos, salidas, capturas e informes que pueden llegar al repo, a un proveedor de modelos o a la revisión en GitHub.

**Evidencia.** Las reglas sobre logs y retención del producto dejan fuera las copias de desarrollo, artefactos de CI, prompts y backups. Sustituir un identificador por un hash puede seguir permitiendo vincular registros a una persona. La ejecución local de Orca tampoco determina dónde se procesa el contenido enviado al modelo.

**Propuesta.** Clasificar los datos en el brief. Usar fixtures sintéticos o anonimizados en spikes, pruebas y mockups. Para cualquier uso excepcional de datos reales, registrar finalidad, destino permitido, acceso y vencimiento. Aplicar una lista permitida de campos y caducidad a las evidencias. Incluir exportación, borrado y tratamiento de restauraciones cuando correspondan a la jurisdicción y al producto. [RGPD, artículos 4, 5 y 25](https://eur-lex.europa.eu/eli/reg/2016/679/oj/eng)

### 8. La arquitectura resuelve la autenticación y deja abierta la autorización de negocio

**Importante · `ARQUITECTURAS.md` §§1.5, 2.1–2.2 y 3 · `FLUJO.md` §§5.1 y 6.** Elegir un proveedor de identidad, validar entradas y limitar peticiones no especifica quién puede actuar sobre cada recurso. Es un hueco inmediato en los perfiles SaaS, API y sistema interno.

**Evidencia.** Un usuario con sesión válida puede solicitar una operación sobre un objeto de otra organización. Un análisis estático, un test de inicio de sesión y un E2E del camino feliz pueden pasar a la vez sin comprobar esa separación.

**Propuesta.** Para cada recurso protegido, especificar sujeto, acción, recurso y ámbito. Añadir tests negativos entre usuarios, roles y organizaciones, incluidos listados, exportaciones y trabajos en segundo plano. Incluir revocación y auditoría de operaciones privilegiadas donde proceda. Convertir estos criterios en parte de la revisión de spec y del carril completo.

### 9. La política de suministro pierde cobertura en la instalación y la generación

**Importante · `HERRAMIENTAS.md` §§1, 6 y 7 · `ARQUITECTURAS.md` §4 · `DISENO-KIT.md` §§1.2 y 8.** Se pide fijar todos los componentes y, a la vez, se recomienda ejecutar `shadcn@latest`. La guardia se concentra en determinados comandos de instalación. El generador, los registros de componentes, los scripts de instalación y las dependencias transitivas también aportan código ejecutable.

**Evidencia.** Un paquete real, antiguo y popular puede publicar una versión problemática. Un componente copiado al repo puede desaparecer del inventario del gestor de paquetes y quedar sin vigilancia de actualizaciones. Un tag o una ruta `--dev` tampoco identifica por sí solo contenido inmutable.

**Propuesta.** Resolver y registrar origen, versión, commit o digest de las piezas ejecutadas. Revisar cambios de manifiestos y lockfiles en CI con independencia de la herramienta que los escribió. Probar instalaciones en un entorno sin secretos. Para componentes copiados, conservar procedencia y un procedimiento de actualización. Hacer que `flujo actualizar` señale expresamente las correcciones de seguridad pendientes en archivos personalizados.

### 10. `flujo nuevo` no instala explícitamente todo el producto que promete

**Importante · `DISENO-KIT.md` §§1–1.2, 9 y 10 · `PREPARACION.md` §§3–4 · `investigacion` §§8 y 11.** La secuencia instala preset y extensión y alterna integraciones. No muestra la instalación o activación del workflow `flujo` ni la verificación de las piezas resueltas por el bundle. La investigación corrige más adelante su descripción inicial del ZIP. La prueba de `append` y del registro de una skill no acredita el ciclo completo.

**Evidencia.** Una instalación puede tener ambas carpetas de skills y seguir ejecutando el workflow estándar con puertas distintas. También puede fallar a mitad y dejar una integración activa distinta de la esperada. Las reglas actuales de actualización solo dicen qué ocurre con archivos locales modificados.

**Propuesta.** Definir un manifiesto verificable de salida y comprobar el workflow efectivo, versiones, comandos y puertas en ambas integraciones. Ensayar instalación limpia, interrupción, reintento y actualización con una personalización local. Ejecutar desde un directorio distinto al generado para comprobar el directorio de trabajo de cada paso. Usar el perfil CLI como primer ensayo integral antes de multiplicarlo por cuatro perfiles.

### 11. La revisión cruzada pierde independencia en cambios mixtos y duplica trabajo en otros

**Importante · `FLUJO.md` §§3–4 y 6 · `DISENO-KIT.md` §§5–6 · `ORCA.md` §§2–4 · `HERRAMIENTAS.md` §7.** El diseño elige un revisor principal de la otra familia, pero hay pasos que lanzan Claude y Codex, otros que asignan siempre Codex y otro que suma revisión automática en GitHub. Si Codex implementa una tarea o aplica un rescate, puede acabar revisando su propio cambio.

**Evidencia.** El paso 7 de Orca asigna Codex después de permitir que Codex implemente. El fallback a otro contexto de Claude tampoco satisface el requisito literal de otra familia. En GitHub, la revisión general de Codex prioriza por defecto P0/P1. Su silencio no acredita que se hayan comprobado todos los requisitos de la spec. [Revisión de PR con Codex](https://developers.openai.com/codex/integrations/github)

**Propuesta.** Registrar la familia autora por tarea y por reparación. En PR mixtos, separar cambios independientes o asignar a cada familia la revisión de las partes escritas por la otra, con una comprobación final de integración. Elegir una sola vía principal de revisión por SHA. Si falta la segunda familia, mostrar la garantía pendiente y aplicar una alternativa humana expresamente autorizada. Incluir el rescate como papel formal en Orca.

### 12. La escalabilidad necesita criterios medibles y semántica de entrega

**Importante · `ARQUITECTURAS.md` §§1.1, 1.5–1.7 y 2.6 · `FLUJO.md` fase 2.** El monolito modular y Postgres son puntos de partida razonables. Faltan criterios para saber cuándo dejan de cumplir el objetivo. La clave de idempotencia y `LISTEN/NOTIFY` aparecen sin precisar persistencia, concurrencia o recuperación.

**Evidencia.** Un consumidor desconectado no puede recuperar una tarea únicamente a partir de una notificación pasada. Dos peticiones simultáneas con la misma clave pueden ejecutar dos efectos si la reserva no es atómica. El test secuencial «aplicar dos veces» no cubre ninguna de las dos situaciones. [Semántica de `NOTIFY` en PostgreSQL](https://www.postgresql.org/docs/current/sql-notify.html)

**Propuesta.** Guardar los trabajos durables en tabla o cola y usar la notificación para despertar al consumidor. Definir unicidad y ámbito de la clave, tratamiento de cargas distintas con la misma clave y conciliación con el proveedor externo. Probar concurrencia, caída y reanudación. Para decidir sobre extracción de servicios, medir latencia, saturación, retraso de cola y necesidades reales de despliegue independiente.

### 13. La política de licencias puede dar un resultado engañoso o no ejecutarse

**Importante · `FLUJO.md` fase 1.5 · `DISENO-KIT.md` §8.2 · `HERRAMIENTAS.md` §7 · `PREPARACION.md` D6.** Clasificar LGPL como «sin problema» y resumir AGPL como publicar cambios por ofrecer un servicio borra condiciones que dependen del uso, la modificación y la distribución. Además, se propone un repositorio privado y se presupone disponible `dependency-review-action`.

**Evidencia.** La sección 13 de AGPL contempla la interacción remota con una versión modificada y la oferta del código correspondiente a los usuarios que interactúan con ella. La acción de GitHub documenta requisitos para repositorios privados y marca `deny-licenses` como opción obsoleta con posible retirada. [Texto de AGPLv3](https://www.gnu.org/licenses/agpl-3.0.en.html) · [Requisitos y opciones de dependency-review-action](https://github.com/actions/dependency-review-action)

**Propuesta.** Evaluar por separado uso interno, SaaS, distribución, modificación y obligaciones de avisos o código fuente. Incluir componentes copiados, assets y licencias desconocidas. Comprobar en `doctor` las capacidades disponibles en el repositorio elegido. Si la acción no está disponible, usar un inventario local de licencias en CI y una política versionada. Un check omitido debe quedar visible como tal.

### 14. El criterio de terminado de UI no demuestra accesibilidad ni localización

**Importante · `FLUJO.md` fases 3–4 y §6 · `ARQUITECTURAS.md` §§1.5 y 4.** La promesa es WCAG 2.2 AA. La evidencia propuesta es axe sin errores y una captura parecida al mockup. También se pide preparar idiomas desde el primer día, sin un criterio que permita aceptarlo.

**Evidencia.** Una pantalla puede pasar axe y presentar un orden de foco inutilizable, mensajes de error que el lector de pantalla no anuncia o controles que desaparecen al ampliar. Una captura en un idioma no detecta truncado, pluralización ni formatos monetarios erróneos. W3C requiere evaluación humana además de herramientas automáticas. [Evaluación de accesibilidad de W3C](https://www.w3.org/WAI/test-evaluate/)

**Propuesta.** Añadir a los recorridos críticos una prueba de teclado, foco, ampliación y lector de pantalla, junto con axe. Para proyectos multilingües, probar un idioma de textos más largos o pseudolocalización, formatos de fecha y dinero y, cuando corresponda, escritura de derecha a izquierda. Pedir al diseñador estados de error, carga y vacío además de la pantalla ideal.

### 15. El carril rápido admite cambios de alto impacto y exige pruebas artificiales en otros

**Importante · `README.md` · `FLUJO.md` §§1, 4 y 6 · `DISENO-KIT.md` §§4.1–4.2.** «Toda funcionalidad requiere spec aprobada» convive con cambios sin spec cuya definición de terminado sigue exigiéndola. Las cuatro exclusiones del carril rápido dejan pasar, por ejemplo, una modificación sensible de CI o una actualización de autenticación. Un cambio de texto o una actualización sin fallo previo tampoco tiene necesariamente un test rojo útil.

**Evidencia.** Un comando puede detectar rutas y clases de cambio. No siempre puede deducir del diff el impacto de una dependencia o de un contrato implícito. La propia máquina de estados limita la edición a tests o `src/`, aunque un arreglo válido puede requerir migraciones, configuración, recursos o archivos de instalación.

**Propuesta.** Definir dos criterios de terminado. Reservar el carril rápido a cambios de riesgo bajo verificable y excluir expresamente permisos, autenticación, CI, despliegue, guardias y migraciones. Pedir rojo reproducible para defectos de comportamiento. Para texto, configuración o dependencias, pedir evidencia adecuada al cambio. Si un test inestable era la única prueba de un criterio, exigir cobertura sustitutiva antes de retirarlo.

### 16. El primer corte excede lo que una o dos personas pueden operar y costear con claridad

**Importante · `PREPARACION.md` §§1–4 · `FLUJO.md` fases 0 y 5 · `HERRAMIENTAS.md` §§2–8 · `ORCA.md` §§3 y 5.** El arranque mezcla once decisiones, cuatro perfiles, varias cuentas, revisiones locales y remotas, dos escáneres de dependencias, evaluaciones repetidas y herramientas opcionales tratadas como preparación. No hay presupuesto por funcionalidad ni regla para reservar cuota al revisor.

**Evidencia.** El propio diseño empieza a construir por CLI y reconoce evidencia débil sobre multiplicadores de cuota, duración de tareas y ventajas de varios agentes. Un límite por RAM no limita facturación, latencia ni agotamiento de la cuenta que debe cerrar la revisión.

**Propuesta.** Para el piloto, una cuenta por familia, un escritor, un revisor, perfil CLI y un solo camino de instalación y revisión. Distinguir en `doctor` lo indispensable para ese perfil, lo opcional y lo que requiere una intervención humana. Registrar duración, gasto o consumo observable, reintentos y hallazgos aceptados por funcionalidad. Reservar capacidad para la revisión antes de abrir workers o generar variantes visuales. Activar herramientas adicionales cuando cubran una necesidad demostrada.

### 17. Algunas conclusiones de investigación han perdido su ámbito original

**Menor · `FLUJO.md` §§1 y 3 · `ARQUITECTURAS.md` §§1.1 y 2.4 · `investigacion` §§1, 3, 7 y 12.** El resultado de TDD sí tiene respaldo, pero procede de 20 aplicaciones web y depende del modelo y del método. Los 30 minutos por tarea, 30 ingenieros para microservicios y el multiplicador de imágenes proceden de fuentes de otra calidad. La evidencia mezcla además dos clasificaciones OWASP.

**Evidencia.** El estudio reporta 15,5–23,7 puntos de mejora con modelos suficientemente capaces. En la lista oficial de aplicaciones LLM consultada, *Excessive Agency* figura como `LLM06:2025`. OWASP publica por separado su lista de aplicaciones agénticas para 2026. [Estudio original de TDD](https://arxiv.org/abs/2605.17242) · [OWASP para aplicaciones LLM](https://genai.owasp.org/llm-top-10/) · [OWASP para aplicaciones agénticas](https://genai.owasp.org/resource/owasp-top-10-for-agentic-applications-for-2026/)

**Propuesta.** Marcar junto a cada conclusión si es prueba local, documentación de versión, estudio acotado o experiencia comunitaria. Usar los números anecdóticos como hipótesis para el piloto. La selección de modelos, herramientas y duración debe responder a mediciones del kit.

### 18. Varias instrucciones de arranque ya desorientan al operador

**Menor · `PREPARACION.md` §2 · `FLUJO.md` fases 0 y 4, §§7–8 · `DISENO-KIT.md` §§2–3 y 6.** Preparación todavía pide adquirir Codex y descubrir los modelos, aunque el encargo ya aporta versión y catálogo. Los tokens aparecen en `design/tokens.json` y en `docs/diseno/`. El flujo alterna nombres de comandos de extensión, invocaciones de Claude y skills de Codex.

**Evidencia.** La prueba de Spec Kit registra `speckit.flujo.revisar-spec` como skill `speckit-flujo-revisar-spec` en la integración activa. Para alguien que empieza, copiar el identificador interno desde la guía puede bastar para detener el primer ciclo.

**Propuesta.** Dar una única ruta para tokens y una tabla corta con identificador interno, invocación en Claude e invocación en Codex, generada o comprobada durante la instalación. Sustituir «comprar» por detectar sesión, cuenta y acceso efectivos. Indicar en cada decisión humana qué evidencia debe mirar y qué sucede si elige «Cambios».

## Verificación específica de Codex CLI 0.172.0

Los dictámenes siguientes desglosan las afirmaciones del kit. Forman parte de los hallazgos anteriores.

| Afirmación | Dictamen | Consecuencia para el kit |
|---|---|---|
| `read-only` es el sandbox predeterminado de Codex | **Incorrecto como regla general.** Es el valor documentado de `codex exec` sin otra configuración efectiva. En una sesión interactiva de un repo confiable es habitual `workspace-write` con `on-request`. | Seleccionar y comprobar el perfil en cada lanzador. El modo observado en esta revisión tampoco acredita el predeterminado de Orca. [Seguridad](https://developers.openai.com/codex/agent-approvals-security) · [Modo no interactivo](https://developers.openai.com/codex/noninteractive) |
| Existen `read-only`, `workspace-write`, `danger-full-access` y `approval_policy = "on-request"` | **Correcto.** Sandbox y aprobación controlan decisiones distintas. `on-request` permite solicitar ampliaciones y no pregunta por cada operación permitida. | Revisor estricto con `read-only` y `never`. `workspace-write` por sí solo tampoco restringe al escritor a `src/`. [Seguridad y aprobaciones](https://developers.openai.com/codex/agent-approvals-security) |
| Se concatenan instrucciones desde la raíz hasta el directorio actual, con 32 KiB | **Correcto con precisión.** Hay una capa global y después una cadena de proyecto hasta el directorio de trabajo. Se elige como máximo un archivo por nivel, con preferencia por `AGENTS.override.md`. `project_doc_max_bytes` limita el total de documentos de proyecto y vale 32 KiB por defecto. | Un `AGENTS.md` raíz por debajo del límite puede agotar el espacio necesario para las instrucciones locales. Probar el arranque desde los directorios de trabajo reales. [Descubrimiento de AGENTS.md](https://developers.openai.com/codex/guides/agents-md) |
| `.codex/config.toml` y `.codex/hooks.json` son configuración de proyecto sujeta a confianza | **Correcto.** Para hooks ordinarios nuevos o cambiados hay además confianza en la definición concreta mediante `/hooks`. | Comprobar confianza de proyecto y de cada hook en el contexto y cuenta del worker. Una actualización puede requerir nueva revisión aunque el repo ya sea confiable. [Configuración](https://developers.openai.com/codex/config-basic) · [Hooks](https://developers.openai.com/codex/hooks) |
| Los hooks usan JSON compatible con Claude y `permissionDecision: "deny"` bloquea | **Correcto para el contrato documentado de `PreToolUse`. Incorrecto como equivalencia general.** La decisión estructurada va en `hookSpecificOutput` con su evento. También existe salida 2 con motivo en `stderr` para ese bloqueo. `ask` en `PreToolUse` no proporciona la confirmación prometida. | Probar por evento cómo bloquear, aportar contexto o prolongar un turno. `Stop` no sustituye una puerta de merge. [Contrato por evento](https://developers.openai.com/codex/hooks) |
| El shell se presenta como `Bash` y las ediciones como `apply_patch` | **Correcto para esas herramientas. Incorrecto para el conjunto de escrituras.** El parche nativo llega como `apply_patch` y su texto está en `tool_input.command`. Una operación de shell o MCP conserva el nombre y las entradas de su propia herramienta. | Validar todos los destinos de un parche. Limitar por permisos las otras herramientas con capacidad de escritura. [Entradas de hooks](https://developers.openai.com/codex/hooks) |
| `.codex/rules/*.rules` acepta `prefix_rule` y `allow`, `prompt`, `forbidden` | **Correcto.** La capa de proyecto requiere confianza. Las reglas evalúan prefijos de comandos para la ejecución fuera del sandbox. | Los ejemplos de Git y `rm` solo reconocen las formas cubiertas por esos prefijos. Usar pruebas de coincidencia y proteger ramas y credenciales en el sistema que autoriza la operación. [Reglas de ejecución](https://developers.openai.com/codex/rules) |
| `.codex/agents/*.toml` admite `developer_instructions`, `model` y `model_reasoning_effort` | **Correcto.** El agente personalizado también requiere nombre y descripción. **Incorrecto** que generar `sandbox_mode` en ese archivo convierta en solo lectura a un hijo de una sesión con escritura. | Validar el formato y la conducta real del agente generado. Un worker raíz de Orca y un subagente interno de Codex necesitan pruebas diferentes. [Subagentes](https://developers.openai.com/codex/subagents) · [Implementación 0.172.0](https://github.com/openai/codex/blob/rust-v0.172.0/codex-rs/core/src/agent/role.rs) |
| Codex descubre skills del repo en `.agents/skills` y recorta cada cuerpo a unos 8 KB | **Correcto** para el directorio. **Incorrecto** para el recorte por cuerpo. El presupuesto por defecto de la lista inicial es el 2 % de la ventana de contexto, o 8.000 **caracteres** cuando se desconoce su tamaño. El cuerpo se carga al usar la skill. | Dividir documentación por utilidad. Vigilar nombres, descripciones y skills omitidas del catálogo. [Descubrimiento y carga de skills](https://developers.openai.com/codex/skills) |
| `$imagegen` sirve para producir mockups raster | **Correcto en esta sesión.** La skill suministrada describe herramienta integrada sin clave de API y una vía CLI explícita con clave. La segunda usa `gpt-image-2` por defecto. **No verificable** que cada llamada integrada use ese modelo, que todo worker tenga igual acceso o que consuma 3–5 veces más cuota. | Comprobar disponibilidad en el worker diseñador. Para un asset de proyecto, copiar la variante elegida al destino acordado. La skill documenta una ubicación inicial fuera del proyecto. |
| `openai/codex-plugin-cc` ofrece `/codex:review`, `/codex:adversarial-review` y `/codex:rescue` | **Correcto.** Son comandos dentro de Claude Code. Los dos primeros revisan un objetivo de cambios. `rescue` delega una tarea y puede aplicar una reparación. **No verificable** aquí la instalación y combinación exactas de versiones en Orca. | Fijar el plugin y probar el objetivo de revisión. Para una spec fuera del diff, pasar explícitamente el documento. Abrir un contexto de rescate nuevo cuando cambie la tarea. [Plugin oficial](https://github.com/openai/codex-plugin-cc) |
| `@codex review`, revisión automática, `## Code Review Rules` y `@codex security review` en GitHub | **Correcto** como capacidades documentadas. **Incorrecto** presuponer su activación por instalar la CLI local. Requieren conexión, ajustes de revisión y, para seguridad, configuración aplicable. | Comprobar por separado cada integración, el evento que la dispara y el SHA revisado. Definir qué bloquea el merge si el servicio está ausente o no termina. [Integración de GitHub](https://developers.openai.com/codex/integrations/github) |
| `codex exec` admite `--json`, `--output-schema` y `--ephemeral` | **Correcto.** Sirven para eventos estructurados, formato del resultado final y evitar persistir el historial local de esa ejecución, respectivamente. | Un resultado JSON válido todavía puede contener una conclusión incorrecta. Validar SHA, pruebas y código de salida en el ejecutor. [Modo no interactivo](https://developers.openai.com/codex/noninteractive) |
| El mapa `opus → gpt-5.5`, `sonnet/haiku → gpt-5.4-mini` sirve para esta cuenta | **Incorrecto como configuración recomendada para esta cuenta.** El catálogo aportado del 28 de noviembre identifica las familias 6.2, 6.1 y 6 descritas abajo. **No verificable** que todos los lanzadores, cuentas o servicios de GitHub ofrezcan ese mismo catálogo. | Mapear por trabajo y capacidad. Validar identificador y esfuerzo al despachar y registrar los efectivos. Hacer visible cualquier sustitución. |

## Reparto de papeles propuesto para Orca

Mantendría **revisor** como uso principal de Codex. Los cuatro papeles son realistas si cada despacho identifica el commit o documento de entrada, el permiso efectivo y el resultado que debe devolver. Los modelos siguientes son elecciones para el piloto basadas en el catálogo aportado, pendientes de medición sobre tareas del kit.

| Papel | Modelo y esfuerzo iniciales | Encargo y límite |
|---|---|---|
| **Revisor de spec, arquitectura, código o seguridad** | `gpt-6.2-astra` · `high`. `xhigh` para migraciones, permisos o fallos difíciles de revertir. | Sesión raíz de solo lectura. Recibe la base, el SHA candidato, la spec y los resultados del ejecutor. Devuelve hallazgos priorizados y qué quedó sin verificar. Claude revisa los cambios que escribió Codex. |
| **Worker paralelo y escritor de tests cuando corresponda** | `gpt-6.2-sol` · `medium`. `high` si hay concurrencia o invariantes complejas. | Worktree hijo con escritura y una tarea comprobable. Marcar `[P]` solo si se han considerado contratos, esquemas y recursos compartidos. Volver a probar el resultado integrado. Dimensionar por alcance y evidencia, sin imponer un máximo universal de 30 minutos. |
| **Diseñador visual** | `gpt-6.1-terra` · `medium`, con `$imagegen` para producir imágenes. `high` para analizar estados o discrepancias visuales complejas. | Distinguir el modelo que interpreta la pantalla de la herramienta que genera el bitmap. Entregar las variantes pedidas, la selección humana y el destino del asset. Verificar la UI implementada con contenido, navegación y estados reales. |
| **Rescate** | `gpt-6.2-astra` · `xhigh`. Reservar `max` o `ultra` para un caso concreto cuyo impacto y presupuesto lo justifiquen. | Primera entrega de solo lectura con diagnóstico, evidencia y prueba de la hipótesis. Si aplica una reparación, pasa a worktree escritor y Claude revisa el cambio. Incorporar esta transición a `ORCA.md`. |
| **Investigación rutinaria, inventario y alertas** | `gpt-6-luna` · `low`. `gpt-6.2-sol` · `medium` para sintetizar evidencia contradictoria. | Dejar el escaneo periódico en herramientas deterministas. Usar el modelo para eliminar duplicados, explicar impacto y priorizar. Dar a la automatización solo los permisos necesarios para comunicar su resultado. |

## Lo que está bien y conviene conservar

- **Evaluar una base existente antes de construir**, incluyendo salida de datos, mantenimiento y un ADR. Puede ahorrar más trabajo que cualquier optimización de agentes.
- **Worktrees separados, módulos por dominio y límites de importación comprobables.** Son controles comprensibles y económicos para un equipo pequeño.
- **Pruebas con evidencia y revisión sobre el último commit.** La idea central es acertada. Vincular ambas al estado real del servidor la vuelve exigible.
- **Haber documentado el primer canario fallido y la diferencia entre pruebas simuladas y reales.** Es precisamente lo que permitió detectar que varias marcas de verificación eran prematuras.
- **Presets incrementales y cambio de integración probado en Windows.** Esa evidencia local vale más para el primer corte que la popularidad de las herramientas candidatas.

## Preguntas para el autor

1. ¿Qué componente tendrá autoridad para rechazar un despacho si Orca intenta arrancarlo en YOLO, y qué evidencia de ese rechazo podrá inspeccionar la persona?
2. En un proyecto de una sola persona, ¿qué identidad abrirá el PR, cuál aprobará el SHA y qué impedirá desplegar si Orca y GitHub discrepan?
3. ¿Qué datos podrán salir de la máquina hacia cada proveedor y qué artefactos del piloto deberán borrarse al cerrar el ciclo?
4. ¿Qué repositorio y cambio representativo servirán para demostrar, antes de ampliar perfiles, un ciclo completo con rechazo de puerta, reintento de worker y recuperación de una release?