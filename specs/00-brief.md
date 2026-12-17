# 00. Enunciado

Resumen fiel de la prueba técnica "Flutter Mobile + Web (Pokédex)" de Draftea, recibida el 17 de diciembre de 2026. El PDF original no se incluye en el repositorio. Si este resumen y el PDF difieren, manda el PDF.

Cada punto tiene un ID. Los criterios de aceptación de [01-acceptance.md](01-acceptance.md) citan estos IDs en su columna "Origen".

## Qué se evalúa

| ID | Foco |
|---|---|
| E-1 | Calidad de frontend: UX/UI, estados y performance |
| E-2 | Compatibilidad multiplataforma: iOS, Android y Flutter Web |
| E-3 | Arquitectura y criterio técnico, con trade-offs razonables para un timebox corto |
| E-4 | Robustez: manejo de red, errores y soporte offline |

## Timebox

**T-1.** Máximo un día de desarrollo efectivo. Se valora más un alcance pequeño bien resuelto que muchas funciones incompletas.

## Alcance funcional requerido

| ID | Requisito |
|---|---|
| B-1 | Pantalla "Pokédex" con un listado de Pokémon obtenido de PokéAPI |
| B-1.1 | Cada ítem muestra como mínimo nombre, identificador (id o número de Pokédex) e imagen en miniatura. Cómo obtener esos datos queda a criterio del candidato |
| B-1.2 | El listado tiene estados de carga, error y vacío |
| B-1.3 | El listado se navega por páginas: cargar más, scroll infinito o paginado clásico |
| B-2 | Al seleccionar un Pokémon se abre una pantalla de detalle con información relevante, a elección del candidato, que viene de un endpoint de detalle de PokéAPI |
| B-3 | La app funciona con conexión, consumiendo la API, y sin conexión, mostrando datos persistidos previamente |
| B-4 | El manejo de estado se implementa con Cubit de `flutter_bloc` |
| B-5 | La app corre en iOS, Android y Flutter Web (Chrome) |
| B-5.1 | La interfaz es responsive, con al menos dos layouts según el ancho: móvil y escritorio o tablet |
| B-5.2 | Se soporta la orientación horizontal |

## Endpoints

Base: `https://pokeapi.co/api/v2/`. La API es de solo lectura y no requiere autenticación.

| ID | Uso | Petición |
|---|---|---|
| A-1 | Listado paginado | `GET /pokemon?limit={n}&offset={m}` |
| A-2 | Detalle, incluye sprites | `GET /pokemon/{id o nombre}/` |

**A-3.** El endpoint de listado no trae imágenes. Resolver la imagen del listado sin disparar cientos de peticiones es parte del ejercicio.

## Entregable

| ID | Requisito |
|---|---|
| D-1 | Enlace a un repositorio (GitHub, GitLab o Bitbucket) o un archivo comprimido |
| D-2 | README con instrucciones para correr en móvil y en Web |

## Preguntas obligatorias del README

| ID | Tema | Qué pide |
|---|---|---|
| P-1 | Arquitectura y escalabilidad | Qué arquitectura o patrón se usó y por qué sirve para escalar a un producto real, Web incluida |
| P-2 | Trade-offs | Qué se sacrificó por el timebox de un día |
| P-3 | Estado y efectos | El flujo "UI, estado, datos" y cómo se evita el acoplamiento entre capas |
| P-4 | Offline y caché | Qué se guarda, cómo se versiona e invalida, y cómo se resuelve el conflicto entre dato guardado y dato remoto |
| P-5 | Flutter Web | Decisiones para una buena experiencia en Web (responsive, navegación, performance, interacción de escritorio), limitaciones encontradas o previstas y cómo mitigarlas |
| P-6 | Calidad | Tres decisiones de código limpio, cada una con un ejemplo puntual del repositorio |
| P-7 | Testing | Qué se probó y por qué. Si no alcanzó el tiempo, qué pruebas se agregarían primero y qué asegurarían |
| P-8 | Git | Cómo se estructuraron los commits: granularidad, mensajes y convención |
| P-9 | Pendientes | Qué quedó fuera, en una lista priorizada de tres a cinco puntos, con cómo se implementaría cada uno |
