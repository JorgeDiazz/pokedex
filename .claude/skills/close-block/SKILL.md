---
name: close-block
description: Cierra un bloque del plan de trabajo. Verificación completa, datos personales, revisión independiente, lista manual, bitácora, notas de IA, tiempo real y pull request. Úsala cuando el código de un bloque está terminado y antes de darlo por hecho.
---

# Cerrar un bloque

Un bloque es una rama y un pull request. Está cerrado cuando se cumple "Cómo se cierra cada bloque" de `specs/03-plan.md`. En este orden:

1. **Verificación completa**: `tool/check.sh` entero en verde con el árbol limpio, en la punta de la rama, que es el único commit que tiene que pasarlo entero. Cada `feat:` o `fix:` con lógica tiene delante su commit `test:`. Ese par se comprueba con los tests: rojos en el `test:`, por análisis o por una comprobación, y verdes en el siguiente (G-T4).
2. **Datos personales.** El repositorio es público. Revisa todo lo que el bloque añade:

   ```sh
   git diff <base>...HEAD | grep -nE 'DEVELOPMENT_TEAM|/Users/|[[:alnum:]._-]+@[[:alnum:]-]+\.|token|secret|api[_-]?key'
   ```

   Busca el identificador de equipo de Apple, que Xcode vuelve a escribir en `ios/Runner.xcodeproj/project.pbxproj`, correos, rutas con tu usuario, llaves e identificadores de cuentas. Nada de `.planning/`, de `.private/` ni transcripciones (G-P5). Lo que ya entró en un commit se quita de la historia de la rama antes de subirla, no con otro commit encima.
3. **Revisión independiente**: lanza el agente `reviewer` con el bloque y su rama base. Corrige lo que encuentre en commits nuevos. Si la corrección reescribe mucho, se revisa otra vez (AC-H4).
4. **Lista manual**: en `docs/manual-checklist.md`, haz la comprobación de cada criterio del bloque que ya se pueda hacer: su estado pasa a `Verificado a mano`, escrito tal cual, con la fecha y lo que viste. Las demás quedan en `Pendiente` y la matriz las muestra siempre. Un bloque puede cerrarse así; una versión no: antes de etiquetarla, `dart run tool/traceability.dart --strict` tiene que pasar. Solo Jorge decide dejar una comprobación para después: entonces su fila pasa a `Pospuesto` y el criterio entra en los pendientes del README (P-9), con cómo se haría; sin esa mención, la trazabilidad falla. Añade la fila de cualquier criterio del bloque que no pueda tener test, con el número de este bloque: una fila solo vale para el bloque que nombra.
5. **Lo aprendido** (G-P6): un error que se repitió en el bloque pasa a ser una línea de `AGENTS.md`, una regla de `specs/02-guardrails.md`, un hook o un lint. Si una tarea se hizo por primera vez y se va a repetir, su skill se escribe ahora.
6. **Bitácora y notas** (G-P9): en `docs/journal.md`, lo decidido y los cambios de rumbo, con quién lo decidió y dónde quedó escrito; las decisiones nuevas, en `docs/decisions/`. En `ai/notes.md`, qué se delegó, qué decidió Jorge a mano y qué se le corrigió al agente.
7. **Tiempo real**: anota en la columna "Real" del bloque, en `specs/03-plan.md`, el tiempo efectivo, separando construcción y correcciones. Esa celda marca el bloque como cerrado: desde ahí la trazabilidad exige, por cada criterio del bloque, un test que viva donde dice la columna "Tests" del plan o una fila manual para este bloque (AC-H5). Los lugares de esa columna tienen que existir. Un test de otro bloque que nombre el criterio no cuenta. Va en el último commit de la rama, para que CI lo exija en el mismo pull request, junto con la matriz, que se regenera una sola vez y ahí: `dart run tool/traceability.dart`. No la mantengas al día commit por commit. Vuelve a correr `tool/check.sh`.
8. **Pull request**: la rama se sube una sola vez, cuando ya pasó la revisión. Antes, reacomódala sobre `main`. La matriz no lleva totales, así que dos ramas en paralelo ya no chocan en ella y los pull requests no tienen que integrarse de uno en uno; si aun así entra en conflicto, se regenera en lugar de resolverlo a mano. Sube la rama con `git push -u origin <rama>`, nunca a `main`. El título va en formato de commit, porque será el del commit de integración (G-P11), y la descripción cita los criterios que cubre (AC-E13). Si la rama se apoya en otra sin integrar, apunta a esa y lo dice.
9. **CI en verde.** La revisión automática comenta y no bloquea (AC-H8); léela.
10. **Integración**: integra Jorge, o el agente si Jorge lo autorizó para este repositorio (G-P7), sin aplastar commits. No borres una rama integrada mientras otro pull request se apoye en ella: GitHub lo cierra.
