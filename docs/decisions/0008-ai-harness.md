# 0008. Harness de IA

## Contexto

El proyecto se construye en gran parte con agentes, y la vacante pide desarrollo con IA como requisito: cómo se da contexto, cómo se dividen las tareas, cómo se revisa y cómo se detectan errores. Un agente rinde según lo que el repositorio le da para orientarse y lo que le devuelve cuando se equivoca. Eso es el harness: **guías**, que actúan antes de que el agente escriba, y **sensores**, que le responden después.

Es parte del entregable. Se planea, se construye en su propio bloque ([03-plan.md](../../specs/03-plan.md)) y tiene sus criterios (AC-H1 a AC-H8).

## Opciones

1. **Solo un archivo de instrucciones.** Depende de que el agente lo lea y lo obedezca. No hay nada que lo corrija.
2. **Un marco de especificación de terceros** (Spec Kit, OpenSpec, BMAD). Trae su propio formato y sus propios comandos; el proyecto queda atado a la herramienta.
3. **Un harness propio y delgado**, hecho con las piezas estándar de los agentes y con scripts del repositorio.

## Decisión

Opción 3.

### Guías

| Pieza | Dónde | Qué hace |
|---|---|---|
| Instrucciones | `AGENTS.md`, y `CLAUDE.md` que lo importa | Qué es el proyecto, dónde está la especificación, comandos y definición de terminado. Corto y escrito a mano (G-H1) |
| Especificación | `specs/` | Enunciado, criterios con ID, reglas y plan |
| Decisiones y supuestos | `docs/decisions/`, `docs/assumptions.md` | Por qué se eligió cada cosa y qué la haría cambiar |
| Convenciones | `docs/conventions.md` | Reglas de código, de tests, de interfaz, de commits y de ramas, adaptadas de las que Jorge usa en sus proyectos Flutter |
| Diseño | `design/` | Tokens de color, tipografía, espaciado y movimiento, y la especificación de cada pantalla, tomados del prototipo aprobado. Ninguna pantalla se implementa sin leer su especificación |
| Skills | `.claude/skills/` | Pasos de las tareas que se repiten: añadir un criterio con su test, añadir un modelo de API, cambiar el esquema de la base, actualizar los golden y cerrar un bloque |
| Herramientas oficiales | `.mcp.json` | Servidor MCP de Dart y Flutter: analizar, correr tests y consultar pub.dev |

### Sensores

| Pieza | Dónde | Qué detecta |
|---|---|---|
| Verificación única | `tool/check.sh` | Formato, análisis, lints, código generado desactualizado, tests, cobertura y trazabilidad. Con `--quick` corre solo formato y análisis |
| Test de arquitectura | `test/architecture/` | Imports y dependencias prohibidos (G-A1 a G-A7, G-U3, G-U4) |
| Trazabilidad | `tool/traceability.dart` | Tests que nombran un criterio inexistente, y criterios de bloques ya cerrados sin test ni entrada en la lista manual (`docs/manual-checklist.md`). Los de bloques abiertos salen como pendientes. Un bloque está cerrado cuando el plan tiene su tiempo real. Genera `docs/traceability.md` |
| Hooks | `.claude/settings.json` | Formatea cada archivo Dart editado. Impide editar a mano código generado e imágenes golden. Al cerrar un turno corre la verificación rápida y, si falla, se la devuelve al agente una sola vez |
| Agente revisor | `.claude/agents/` | Compara cada bloque con criterios y reglas. No escribió el código que revisa y no lo modifica: en una copia aparte siembra violaciones para ver si las verificaciones las detectan |
| Revisión en CI | Flujo de GitHub | Un agente comenta cada pull request (AC-H8). Se omite si falta el secreto y nunca bloquea la integración |
| Mutation testing | `tool/` | Tests que pasan aunque el código esté mal |

### Lo que enseñó el primer día

Cada punto salió de un error real y ya está convertido en regla o en comprobación (G-P6):

| Qué pasó | En qué quedó |
|---|---|
| Un revisor que solo leyó no vio que tres comprobaciones no fallaban nunca. Otro que sembró violaciones sí | El agente revisor siembra violaciones (AC-H4) |
| Los mensajes de commit no seguían el estándar de Jorge | `tool/check.sh` rechaza un mensaje o un nombre de rama fuera de formato (G-P4, G-P10) |
| Tests que nombraban criterios que no ejercitaban | El revisor lo comprueba, porque la trazabilidad los contaría como cobertura (AC-H5) |
| Un dato personal entró en un commit del proyecto de iOS | Va en la lista de comprobación de cierre de bloque |
| Un prototipo con botones de 28 px pasó la primera revisión | Los tamaños táctiles se miden, no se miran (G-U10) |
| La primera especificación y el primer diseño necesitaron una segunda revisión cada uno | Toda reescritura grande se vuelve a revisar con un agente que no la escribió |

### Registro

- `ai/notes.md`: qué se delegó, qué se decidió a mano y qué se les corrigió a los agentes. Curado; no se publican transcripciones (G-P5).
- Cada error que un agente repite se convierte en una regla, un hook o un lint (G-P6). El harness mejora con el uso.

### Dos reglas de diseño

- **Las comprobaciones viven en scripts.** Los hooks y las skills solo los llaman (G-H2). Así lo que corre el agente, lo que corre una persona y lo que corre CI es lo mismo.
- **El cierre de turno no atrapa al agente.** La verificación rápida no corre tests: en mitad de un ciclo de test primero, un test en rojo es lo esperado. Si falla, el agente recibe el resultado una vez; si vuelve a cerrar, se le deja y el fallo queda a la vista.
- **Las skills se escriben después de hacer la tarea una vez.** Con el harness nacen las de añadir un criterio y cerrar un bloque. Las de modelo de API, esquema y golden se escriben al cerrar el bloque donde eso se hace por primera vez.
- **Sin coautoría.** La configuración del proyecto desactiva la línea que el agente añade a los commits (G-P4).
- **El harness no amplía los permisos del agente.** Puede prohibir, por ejemplo editar código generado; qué se le permite ejecutar sin preguntar lo decide Jorge en su propia configuración.
- **Nada depende de un agente concreto** (G-H3). `AGENTS.md` es el estándar que leen Claude Code, Codex, Cursor y Copilot. Los hooks y el agente revisor están escritos para Claude Code; con otro agente se pierden esos atajos, no las comprobaciones.

### Fuera del repositorio

Los pasos de creación de un proyecto Flutter como este se guardan además como skills personales de Jorge, para repetirlos en otros proyectos. No son parte del entregable.

## Verificado

Contra la documentación de Claude Code, el 17 de diciembre de 2026:

- Un hook previo a la edición puede bloquearla, y uno de cierre de turno puede devolver al agente al trabajo con un mensaje. El de cierre trae una señal para no entrar en bucle y Claude Code limita además las continuaciones seguidas.
- Claude Code lee `AGENTS.md`, pero si existe un `CLAUDE.md` solo lee ese: por eso `CLAUDE.md` lo importa.
- Un agente es de solo lectura si no se le da la herramienta de terminal.
- La revisión automática en CI no corre en pull requests que vienen de un fork, porque GitHub no les entrega secretos.

## Por verificar durante la construcción

- Que los hooks de plugins instalados en el equipo de desarrollo no choquen con los del repositorio. Uno de ellos bloquea `flutter test` por terminal.

- Qué reglas y skills oficiales de Flutter y de VGV conviene referenciar en lugar de reescribir.
- Que el hook de cierre de turno no vuelva lento el trabajo: si la verificación rápida pasa de unos segundos, se reduce su alcance.

## Qué sacrificamos

- Mantener el harness es trabajo: una skill desactualizada guía mal.
- Los hooks son específicos de una herramienta.
- La revisión en CI necesita un secreto que añade Jorge.

## Qué nos haría cambiar

- Un equipo con agentes distintos: los hooks pasarían a ganchos de git, que sirven a todos.
- Skills que crecen en número: pruebas automáticas de las propias skills.
