# Notas sobre el uso de IA

Este proyecto se construyó con agentes de IA. Aquí queda qué les delegué, qué decidí yo y qué les corregí. Son notas curadas: no se publican transcripciones.

## Cómo trabajo con el agente

- **Contexto.** El agente no arranca de un prompt, arranca de una [especificación](../specs/): el enunciado resumido con un ID por requisito, criterios de aceptación verificables, reglas del proyecto y una decisión escrita por cada elección técnica.
- **Tareas.** El trabajo va en [bloques](../specs/03-plan.md). Cada bloque es una rama y un pull request, y dice qué criterios cubre.
- **Revisión.** Un segundo agente, que no escribió el código, compara cada bloque con los criterios y las reglas. Yo reviso el pull request.
- **Errores.** No dependo de leer cada línea. Un solo comando verifica formato, análisis, tests, cobertura, arquitectura y que cada criterio tenga su test. Un error que el agente repite se convierte en una regla o en una comprobación.

El detalle está en la [decisión 0008](../docs/decisions/0008-ai-harness.md).

## Registro

### Preparación, del 15 al 17 de diciembre de 2026

**Delegué**

- Resumir el enunciado y redactar la especificación.
- Comprobar la API con peticiones reales: tamaños, cabeceras de caché, permisos de origen y fin de la paginación.
- Comprobar el build web en un proyecto desechable: qué service worker genera Flutter y de dónde carga el motor gráfico.
- Verificar versiones y compatibilidad de los paquetes en pub.dev.
- Una revisión de la especificación hecha por otro agente, con el encargo de leerla como quien tiene que construirla sin poder preguntar.

**Decidí yo**

- Arquitectura con dominio explícito, en lugar de la primera propuesta en tres paquetes.
- Flutter 3.50.3, demo en Firebase Hosting, interfaz en español e inglés.
- Construir con prácticas de proyecto grande aunque la app sea pequeña.
- Que el tiempo no fuera motivo para recortar.
- Que el harness de IA fuera un entregable con su propio bloque.
- Documentar cada decisión el mismo día.

**Corregí**

| Qué hizo el agente | Qué cambié | En qué quedó |
|---|---|---|
| Preguntó cosas que el enunciado ya respondía | Leer el enunciado completo antes de actuar | El resumen con IDs es lo primero que se escribe |
| Dio la arquitectura por cerrada antes de tiempo | Reabrirla y comparar con entregas públicas de la misma prueba | Decisión 0001 |
| Proponía una práctica solo cuando yo la mencionaba | Hacer el barrido completo por adelantado | Cada decisión lista opciones y lo que la haría cambiar |
| Recomendó escribir los modelos a mano por ser solo tres | Generación de código desde el inicio | Decisión 0007 |
| Armó un presupuesto de ocho horas con lista de recortes | Plan de cuatro días sin recortes | Regla G-P8 |
| Dejó el harness como una línea dentro del andamiaje | Bloque, decisión y criterios propios | Decisión 0008 |

**Lo que encontró la revisión independiente**

Cuatro huecos en la primera versión de la especificación, todos corregidos antes de construir:

- El aviso de "sin conexión" no podía aparecer con datos vigentes, porque no había petición que fallara.
- Paginar y revalidar una página chocaban.
- Los estados de error y vacío se pisaban.
- El presupuesto de tiempo no cerraba.

**Segunda revisión independiente, sobre la especificación reescrita**

Encontró once puntos más, también corregidos antes de construir. Los que más habrían costado:

- La comprobación de trazabilidad habría dejado CI en rojo durante casi todo el proyecto.
- Un hook podía atrapar al agente en un bucle en mitad de un ciclo de test primero.
- Al contrato del repositorio le faltaban piezas que los Cubits necesitaban.
- En Flutter 3.50 Material vive en otro paquete, algo que el agente que escribió la especificación no sabía. El revisor lo comprobó en el SDK.
