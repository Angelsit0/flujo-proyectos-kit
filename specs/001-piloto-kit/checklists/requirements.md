# Specification Quality Checklist: Piloto del kit flujo (v0.1)

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-01
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs) — ver nota 1
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders — ver nota 2
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain — FR-021 resuelto el 2026-12-01, ver nota 3
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details) — ver nota 1
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification — ver nota 1

## Notes

1. **Nombres de herramientas en la spec, a propósito.** El producto es un kit para desarrolladores:
   sus comandos (`flujo nuevo`, `flujo revisar`…), Spec Kit, pytest, GitHub y los rulesets son la
   interfaz con el usuario o restricciones ya decididas en el diseño aprobado (DISENO-KIT v5, D1 a
   D14), no decisiones de implementación. La spec no fija cómo se construye nada: estructura de
   módulos, bibliotecas, formato interno de la evidencia o mecanismo del intermediario del ejecutor
   quedan para `/speckit-plan`.
2. **Lector**: el dueño, que conoce el diseño. Se evita la jerga de implementación, no la del
   dominio (PR, SHA, ruleset).
3. **FR-021** (identidad que usa el motor del ejecutor) es una decisión de seguridad con varias
   opciones razonables y sin una por defecto en el diseño (PREPARACION.md §3.2.2). El dueño eligió
   el intermediario local con la cuenta dedicada `ejecutor` (spec, "Clarifications").
4. **Ronda 1 de Codex (2026-12-01, `NO LISTO`)**: 8 bloqueantes sobre comprobabilidad (TDD, canario
   del revisor, red durante la construcción, guardias desde el worktree, veredictos del check,
   puerta 1 en el ejecutor, secretos antes de salir, superficies de credenciales). Corregidos en la
   spec (FR-007, FR-009, FR-011 a FR-013, FR-020 a FR-024, FR-034, FR-034a, FR-036, FR-052, FR-053,
   SC-001, SC-003, SC-006), la constitución (II y III), research, contratos y tareas.
5. **Ronda 2 de Codex (2026-12-01, `NO LISTO`)**: 7 resueltos y 8 en parte de la ronda 1; 7
   bloqueantes (intento adverso que no invalida el verde, spec cambiable en un PR de código, puerta 1
   antes del despacho y carril rápido en el ejecutor, guardias registradas solo en el proyecto, CI del
   perfil fuera del check, rojo mixto y aserción equivocada, arranque manual sin controles).
   Corregidos con FR-009, FR-012a, FR-013, FR-022, FR-022a, FR-023, FR-033, FR-034, FR-034b, FR-036a,
   FR-045, la constitución (II y III), research, contratos, tareas y PILOTO.md §0 y §3.
6. **Ronda 3 de Codex (2026-12-01, `NO LISTO`)**: 7 bloqueantes (verde que sobrevive a un cambio de
   base o a un CI repetido, detector que solo mira el diff final, procedimiento manual sin el perfil
   dedicado, carril rápido que admite `specs/`, procedencia del CI, rojo sin pareja, hooks de Git
   del escritor). Corregidos con FR-011, FR-012a, FR-022a, FR-023, FR-034 (CI informativo),
   FR-034c (rama actualizada), FR-036a, FR-045, FR-046, la constitución II, research (R4, R6 a R9,
   R13), contratos, tareas (T005 nueva; despliegue con proyecto mínimo en `flujo-prueba`) y
   PILOTO.md §0 y §3, DISENO-KIT §7.1 y §7.4, ESTADO.md §4.
7. **Ronda 4 de Codex (2026-12-01, `NO LISTO`)**: 9 pendientes de la ronda 3 resueltos (CI
   informativo aceptado como decisión viable); 6 bloqueantes (procedimiento manual que comprueba
   después de enviar, informe ligado a otra verificación, pasos del ejecutor no fijados, hooks de Git
   y de Claude preexistentes, respuestas del carril rápido, push de una referencia móvil). Corregidos
   con FR-012a, FR-013, FR-021a, FR-023, FR-024, FR-034, FR-046, FR-047 (decisión del dueño: dos
   alternativas a verificar en T017, por el hook de Orca), FR-052, la constitución II, research,
   contratos, tareas (T017 nueva), PILOTO.md §0 y §3, DISENO-KIT §8.3 y el quickstart.
8. **Ronda 5 de Codex (2026-12-01, `NO LISTO`)**: 6 de los 10 pendientes de la ronda 4 resueltos; 5
   bloqueantes (resumen de arranque incompleto y sin filtrar, alternativa B que no protege cada
   arranque de Orca, evidencia por tipo del carril rápido, carrera de `pr listo`, secretos en el
   resumen de Actions). Corregidos con FR-013, FR-034b, FR-047, FR-052a (nuevo), los supuestos de
   arranque, research (R6, R9, R13), contratos, data-model y tareas (T004, T005, T014, T017, T037,
   T049, T058, T062, T065).
9. **Ronda 6 de Codex (2026-12-01, `NO LISTO`)**: 7 de 9 pendientes de la ronda 5 resueltos; 5
   bloqueantes (arranque juzgado por la versión del PR, corte entre borrador y pendiente, arranque
   del coordinador en la alternativa B, sustituto ajeno al criterio, ensayo manual que admitía el
   push con marcador). Corregidos con FR-034b, FR-047, FR-052a, el supuesto de arranque (juez de la
   base, dueño pasa los PR a listo hasta T061), research (R9, R13), contratos, data-model y tareas
   (T004, T005, T014, T017, T049, T058, T062, T065).
10. **Ronda 7 de Codex (2026-12-01, `NO LISTO`)**: los 5 bloqueantes de la ronda 6 resueltos; 4
    nuevos (verde no atado a `Spec:` ni a la etiqueta de workflows, retiro de un test sin cobertura
    restante, rápido de producción sin rojo en el repo del kit, título y cuerpo del PR sin detector)
    y 2 importantes. Corregidos con FR-012a, FR-034b, FR-052a, el supuesto de arranque, research,
    contratos y tareas (T012, T014, T051, T052, T058, T065).
11. **Ronda 8 de Codex (2026-12-03, `NO LISTO`)**: 4 de los 6 pendientes de la ronda 7 resueltos; 5
    bloqueantes (título y cuerpo del PR fuera del procedimiento manual, parte de evidencia borrada
    después del verde, par informe-evidencia viejo durante el arranque, commit de producción
    deshecho en un rápido del kit, informe final previo al SHA que se aprueba). Corregidos con
    FR-034b, FR-052a, el supuesto de arranque, PILOTO.md §0 (pasos 7 a 9), research, contratos,
    tareas (T005, T043, T058, T060, T061, T065) y ESTADO.md. Desde la ronda 9, la revisión es sobre
    el HEAD del PR en borrador.
12. **Ronda 9 de Codex (2026-12-03, `NO LISTO`, sobre el HEAD `9e1b95f` del PR #8)**: los
    pendientes de la ronda 8 resueltos salvo uno en parte; 3 bloqueantes (edición que quita el
    encabezado, texto de una revisión cambiado sin digest esperado, informe favorable anterior a
    otra revisión durante el arranque) y 1 importante (los dos workflows del juez en el proyecto
    generado). Corregidos con FR-034b, el supuesto de arranque, PILOTO.md §0 paso 9, research,
    contrato del check y tareas (T043, T058, T060, T064, T065, T072, T078).
13. **Ronda 10 de Codex (2026-12-04, `NO LISTO`, sobre el HEAD `acf31ef` del PR #8)**: los
    pendientes de la ronda 9 resueltos; 3 bloqueantes (edición durante un recálculo del check,
    informe alterado durante el arranque, `ImportError`/`AttributeError` sobre un nombre existente)
    y 2 importantes (paso 9 por papel, versiones observadas frente a fijadas). Corregidos con
    FR-034b, los supuestos de arranque y versiones, PILOTO.md §0 paso 9, la constitución II y las
    versiones fijadas, research (R7, R9, R13), contratos (CLI y check), plan y tareas (T003, T004,
    T014, T015, T043, T045, T046, T047, T056, T060, T065).
14. **Ronda 11 de Codex (2026-12-04, `NO LISTO`, sobre `ac3b2d3`)**: los importantes 4 y 5 de la
    ronda 10 resueltos y los bloqueantes 1 a 3 en parte; 4 bloqueantes (cotejo que sigue pareciendo
    vigente tras borrar una parte, fallo del workflow auxiliar con el verde en pie, excepción
    atribuida al módulo equivocado, dos PR con el mismo HEAD), 1 importante (`leido` al final de la
    lectura) y 1 menor (versiones operativas). Corregidos con FR-032, FR-034b, el supuesto del
    riesgo aceptado, PILOTO.md §0 paso 9, la constitución II, research (R5, R7, R9, R13, hooks),
    contratos (CLI y check) y tareas (T004, T014, T016, T017, T036, T043, T047, T060, T064, T065).
15. **Ronda 12 de Codex (2026-12-04, `NO LISTO`, sobre `4eda572`)**: los hallazgos de la ronda 11
    resueltos salvo el 2 en parte; 4 bloqueantes (parte editada entre la última lectura y el cotejo,
    intento manual interrumpido invisible, evaluación vieja que restablece el verde, dos aserciones
    con el mismo mensaje), 1 importante (orden de `flujo-vigente` en T064) y 1 menor (permisos y
    "dos controles" en las guías). Corregidos con FR-034b, PILOTO.md §0 pasos 6 y 9, la constitución
    II, research (R7, R9), contratos (CLI y check), DISENO-KIT §8.3, PREPARACION §3.1 y tareas (T004,
    T016, T043, T047, T060, T064, T065).
16. **Ronda 13 de Codex (2026-12-04, `NO LISTO`, sobre `2cf9dc6`)**: 4 bloqueantes y 1 menor. Por
    decisión del dueño se corrigieron el carril rápido como intento, el origen del `AssertionError` y
    el menor; el índice alterado y la ventana de `flujo-vigente` quedan como riesgo aceptado y
    medición de T016. Desde aquí rige la regla de corte de PILOTO.md §0.
17. **Ronda 14 de Codex (2026-12-04, `NO LISTO`, sobre `4730bec`, con la regla de corte)**: 1
    bloqueante (filtros, `textconv` y drivers de Git que podían correr código del proyecto en
    Windows) y 3 menores. Corregidos con FR-046, la constitución II y tareas (T016, T022, T030, T033).
18. Items marked incomplete require spec updates before `/speckit-clarify` or `/speckit-plan`.
