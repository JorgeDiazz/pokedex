---
name: add-criterion
description: Añade o cambia un criterio de aceptación junto con su test y su lugar en el plan. Úsala cuando aparece un requisito nuevo, cuando un criterio cambia de alcance o cuando un test necesita un criterio que todavía no existe.
---

# Añadir un criterio con su test

El criterio, su bloque y su test entran juntos. Si no, `tool/check.sh` falla: de inmediato cuando un test nombra un criterio que no existe, y al cerrar el bloque cuando un criterio no tiene test (AC-H5).

1. **Decide qué es.** Un criterio dice algo que se puede comprobar desde fuera y va en `specs/01-acceptance.md`. Una restricción sobre cómo se escribe el código es una regla y va en `specs/02-guardrails.md`, con su forma de comprobarla. Si amplía lo que el proyecto promete, pregunta antes a Jorge: el alcance no cambia en silencio.
2. **Escribe la fila** en la tabla de su grupo, con el siguiente número libre (`AC-L16`). Un ID no se reutiliza ni se renumera. El criterio es una frase verificable, con cifras donde las haya; el origen es un ID de `specs/00-brief.md` o "Propio".
3. **Dale un bloque**: añade el ID a la columna "Criterios" del bloque que lo construye en `specs/03-plan.md`. Un criterio sin bloque hace fallar la trazabilidad.
4. **Escribe primero el test** y míralo fallar por la razón correcta (G-T4). El ID va en la descripción del test, no en la de su grupo: `test('AC-L16 muestra…', …)`. Un test cita solo lo que ejercita: si rompes el código del criterio, ese test tiene que fallar.
5. **Si no se puede automatizar**, porque depende de un dispositivo, de GitHub o de leer un documento, añade una fila a `docs/manual-checklist.md` con la forma de comprobarlo. Es la excepción, no el atajo.
6. **Implementa** hasta que el test pase.
7. **Regenera la matriz y verifica**:

   ```sh
   dart run tool/traceability.dart   # reescribe docs/traceability.md
   tool/check.sh
   ```

8. **Un commit** con el criterio, el test, el código y la matriz, y el ID entre paréntesis en el cuerpo (G-P4).
9. **Anótalo** en `docs/journal.md`: qué criterio entró o cambió, por qué y quién lo decidió (G-P9).

Para quitar o rebajar un criterio hace falta una razón técnica o de alcance escrita, nunca el tiempo (G-P8), y la decisión es de Jorge.
