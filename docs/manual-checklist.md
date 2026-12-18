# Lista de verificación manual

Criterios que ningún test puede comprobar: dependen de GitHub, de un dispositivo o de leer un documento con criterio. El script de trazabilidad (AC-H5) acepta una fila de esta tabla como evidencia de un criterio, igual que acepta un test que lo nombra.

Cómo se mantiene:

- Un criterio entra aquí solo cuando no se puede automatizar. Si un test puede fallar por él, lleva test y no fila.
- Una fila por criterio, con su ID en la primera columna. El script lee esa columna.
- Al cerrar un bloque se recorren las filas de sus criterios y se anota la fecha y lo que se vio. Hasta entonces la última columna dice "Pendiente": la fila cuenta como evidencia, pero la [matriz](traceability.md) muestra el criterio como pendiente de verificación manual.
- Las comprobaciones en dispositivos y navegadores (Android, iOS, Chrome, Safari y Firefox) se añaden en el bloque de entrega del [plan](../specs/03-plan.md).

| Criterio | Cómo se comprueba | Última comprobación |
|---|---|---|
| AC-E3 | Leer `.github/workflows/ci.yml`: el único paso propio del trabajo `check` es `tool/check.sh`. Comparar los pasos que imprime en local con los del registro de CI | 18 de diciembre de 2026: el trabajo solo llama a `tool/check.sh` |
| AC-E13 | En GitHub, cada pull request integrado en `main` tiene CI en verde y cita en su descripción los criterios o el bloque que cubre. `git log --first-parent origin/main` no muestra commits subidos directo | 18 de diciembre de 2026: #1 y #2 integrados por pull request, el #2 con CI en verde. El #1 es anterior a CI |
| AC-H1 | Leer `AGENTS.md` completo: dice qué es el proyecto, dónde está la especificación, los comandos y cuándo un bloque está terminado, y enlaza la especificación en lugar de repetirla. `CLAUDE.md` solo lo importa. El largo lo comprueba `tool/check.sh` (G-H1) | Pendiente |
| AC-H2 | Seguir cada skill de `.claude/skills/` al pie de la letra en una rama de prueba: sus pasos y comandos siguen siendo ciertos. Las de modelo de API, esquema y golden nacen al cerrar los bloques 6 y 11 | Pendiente |
| AC-H4 | Lanzar el agente `reviewer` sobre la rama del bloque: su informe dice, por cada violación sembrada, qué comprobación la detectó, y `git status` del repositorio queda igual que antes | Pendiente |
| AC-H6 | Abrir el repositorio con Claude Code: pide aprobar el servidor `dart` de `.mcp.json` y `/mcp` lo muestra conectado | Pendiente |
| AC-H7 | Leer `ai/notes.md`: recoge qué se delegó, qué se decidió a mano y qué se corrigió en el bloque que se cierra, y no contiene transcripciones | Pendiente |
| AC-H8 | Abrir un pull request desde una rama del repositorio: el trabajo `Agent review` deja su comentario o, si falta el secreto, se omite con un aviso. En los dos casos termina en verde | Pendiente |
