# Lista de verificación manual

Criterios que ningún test puede comprobar: dependen de GitHub, de un dispositivo o de leer un documento con criterio. El script de trazabilidad (AC-H5) acepta una fila de esta tabla como evidencia de un criterio, igual que acepta un test que lo nombra.

Cómo se mantiene:

- Un criterio entra aquí solo cuando no se puede automatizar. Si un test puede fallar por él, lleva test y no fila.
- Una fila por criterio, con su ID en la primera columna.
- La columna "Estado" tiene dos valores: `Pendiente` y `Verificado a mano`. El script solo da por hecha una comprobación con el segundo, escrito tal cual.
- Una fila pendiente cuenta como evidencia, porque algunas comprobaciones solo se pueden hacer más adelante. La [matriz](traceability.md) la muestra siempre como pendiente de verificación manual, tenga test el criterio o no.
- Al cerrar un bloque se recorren las filas de sus criterios. Las que se puedan comprobar pasan a `Verificado a mano`, con la fecha y lo que se vio.
- Las comprobaciones en dispositivos y navegadores (Android, iOS, Chrome, Safari y Firefox) se añaden en el bloque de entrega del [plan](../specs/03-plan.md).

| Criterio | Cómo se comprueba | Estado | Fecha y lo que se vio |
|---|---|---|---|
| AC-E3 | Leer `.github/workflows/ci.yml`: el único paso propio del trabajo `check` es `tool/check.sh`. Comparar los pasos que imprime en local con los del registro de CI | Verificado a mano | 2026-12-18: el trabajo solo llama a `tool/check.sh`, y con ese nombre pasó en los pull requests #2, #3, #4 y #6 |
| AC-E13 | En GitHub, cada pull request integrado en `main` tiene CI en verde y cita en su descripción los criterios o el bloque que cubre. `git log --first-parent origin/main` no muestra commits subidos directo | Verificado a mano | 2026-12-18: #1, #2, #3, #4 y #6 entraron por pull request y citan su bloque, sus criterios o sus reglas; del #2 en adelante, con CI en verde. El #1 es anterior a CI. Fuera de ellos solo está el commit inicial vacío |
| AC-H1 | Leer `AGENTS.md` completo: dice qué es el proyecto, dónde está la especificación, los comandos y cuándo un bloque está terminado, y enlaza la especificación en lugar de repetirla. El largo y el import de `CLAUDE.md` ya tienen test (G-H1) | Verificado a mano | 2026-12-18: leída completa tras integrarla. Dice qué es el proyecto, enlaza los cuatro archivos de la especificación sin repetirlos, lista los comandos y dice cuándo un bloque está terminado |
| AC-H2 | Seguir cada skill de `.claude/skills/` al pie de la letra en una rama de prueba: sus pasos y comandos siguen siendo ciertos. Las de modelo de API, esquema y golden nacen al cerrar los bloques 6 y 11 | Pendiente | 2026-12-18: `close-block` se siguió paso a paso para cerrar el bloque 3 y sus pasos son ciertos. Falta seguir `add-criterion` |
| AC-H4 | Lanzar el agente `reviewer` sobre la rama del bloque: su informe dice, por cada violación sembrada, qué comprobación la detectó, y `git status` del repositorio queda igual que antes | Pendiente | |
| AC-H6 | Abrir el repositorio con Claude Code: pide aprobar el servidor `dart` de `.mcp.json` y `/mcp` lo muestra conectado | Pendiente | 2026-12-18: `claude mcp list` muestra el servidor `dart` a la espera de aprobación. Falta aprobarlo y verlo conectado |
| AC-H7 | Leer `ai/notes.md`: recoge qué se delegó, qué se decidió a mano y qué se corrigió en el bloque que se cierra, y no contiene transcripciones | Verificado a mano | 2026-12-18: tiene lo delegado, lo decidido a mano y lo corregido de la preparación y de los bloques 2 y 3, y lo que encontró cada revisión. No contiene transcripciones. Se vuelve a leer en el bloque 15 |
| AC-H8 | Abrir un pull request desde una rama del repositorio: el trabajo `Agent review` deja su comentario o, si falta el secreto, se omite con un aviso. En los dos casos termina en verde | Pendiente | 2026-12-18: en el pull request #5, sin secreto, el trabajo se omitió con su aviso y terminó en verde. Falta verlo comentar |
