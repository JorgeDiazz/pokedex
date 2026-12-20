---
name: add-criterion
description: Añade o cambia un criterio de aceptación junto con su test y su lugar en el plan. Úsala cuando aparece un requisito nuevo, cuando un criterio cambia de alcance o cuando un test necesita un criterio que todavía no existe.
---

# Añadir un criterio con su test

El criterio, su bloque y su test entran en la misma rama. Si no, `tool/check.sh` falla: de inmediato cuando un test nombra un criterio que no existe, y cuando se cierra un bloque con un criterio sin test propio ni fila manual (AC-H5).

1. **Decide qué es.** Un criterio dice algo que se puede comprobar desde fuera y va en `specs/01-acceptance.md`. Una restricción sobre cómo se escribe el código es una regla y va en `specs/02-guardrails.md`, con su forma de comprobarla. Si amplía lo que el proyecto promete, pregunta antes a Jorge: el alcance no cambia en silencio.
2. **Escribe la fila** en la tabla de su grupo, con el siguiente número libre (`AC-L16`). Un ID no se reutiliza ni se renumera. El criterio es una frase verificable, con cifras donde las haya; el origen es un ID de `specs/00-brief.md` o "Propio"; la prioridad, *Obligatorio* si lo pide la prueba o *Importante* si es decisión nuestra (encabezado de `specs/01-acceptance.md`).
3. **Dale un bloque**: añade el ID a la columna "Criterios" del bloque que lo construye en `specs/03-plan.md`. Un criterio sin bloque hace fallar la trazabilidad. Si ese bloque ya está cerrado (tiene su tiempo en la columna "Real"), la trazabilidad exige desde ya su test o su fila manual para ese bloque: el criterio, su bloque y su evidencia entran en la misma rama. La fila y el bloque van en un commit `docs:`.
4. **Escribe primero el test** y míralo fallar por la razón correcta. El ID va en la descripción del test, no en la de su grupo: `test('AC-L16 muestra…', …)`. Un test cita solo lo que ejercita: si rompes el código del criterio, ese test tiene que fallar. Vive donde la columna "Tests" del plan dice que viven los tests de su bloque: desde otro lugar se lista en la matriz, pero no es evidencia. Súbelo solo, en un commit `test:` que queda en rojo (G-T4). Si el criterio describe algo que la app ya hace, el test llega en verde: entonces va en un commit `test:` cuya descripción empieza por `pin`, y lo ves fallar rompiendo a propósito el código que ejercita, sin subir esa rotura ([convenciones](../../../docs/conventions.md), "Pin"). Los pasos 6 y 8 no aplican.
5. **Si no se puede automatizar**, porque depende de un dispositivo, de GitHub o de leer un documento, añade una fila a `docs/manual-checklist.md` con el número de su bloque y la forma de comprobarlo. Si el criterio es de dos bloques, una fila por cada uno que no tenga test propio. Es la excepción, no el atajo.
6. **Implementa** hasta que el test pase.
7. **Verifica** con `tool/check.sh`. Mientras la rama no termine, lo único que puede quedar en rojo es el paso de trazabilidad, porque la matriz se regenera al final: solo la punta tiene que pasar entera.
8. **El commit que lo hace pasar**, `feat:` o `fix:`, con el código, y el ID entre paréntesis en el cuerpo (G-P4). Los títulos van con `git commit -m`: un control del equipo de desarrollo de Jorge, fuera de este repositorio, rechaza un `feat:` o un `fix:` sin un `test:` anterior en la rama. Mira la rama de la carpeta desde la que trabaja el agente, y no si ese `test:` quedó en rojo: eso lo comprueban la revisión y los tests de cada commit.
9. **Anótalo** en `docs/journal.md`: qué criterio entró o cambió, por qué y quién lo decidió (G-P9), en un commit `docs:`.
10. **La matriz** se regenera una sola vez, en el último commit de la rama: `dart run tool/traceability.dart`. `tool/check.sh` tiene que pasar ahí.

Para quitar o rebajar un criterio hace falta una razón técnica o de alcance escrita, nunca el tiempo (G-P8), y la decisión es de Jorge.
