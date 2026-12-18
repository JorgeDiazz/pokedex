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
- La dirección visual, eligiendo entre tres prototipos interactivos después de descartar un primer diseño demasiado sobrio.

**Corregí**

| Qué hizo el agente | Qué cambié | En qué quedó |
|---|---|---|
| Preguntó cosas que el enunciado ya respondía | Leer el enunciado completo antes de actuar | El resumen con IDs es lo primero que se escribe |
| Dio la arquitectura por cerrada antes de tiempo | Reabrirla y comparar con entregas públicas de la misma prueba | Decisión 0001 |
| Proponía una práctica solo cuando yo la mencionaba | Hacer el barrido completo por adelantado | Cada decisión lista opciones y lo que la haría cambiar |
| Recomendó escribir los modelos a mano por ser solo tres | Generación de código desde el inicio | Decisión 0007 |
| Armó un presupuesto de ocho horas con lista de recortes | Plan de cuatro días sin recortes | Regla G-P8 |
| Dejó el harness como una línea dentro del andamiaje | Bloque, decisión y criterios propios | Decisión 0008 |
| Escribió los cuerpos de los commits como párrafos y nombró ramas con guiones | Le hice usar mi estándar de commits y ramas, y exigirlo en la verificación | Reglas G-P4, G-P10 y G-P11 |
| Dibujó en el prototipo botones de 28 px con un área táctil invisible alrededor | Pedí tamaños reales de 48 px y que se midieran en teléfono | Criterio AC-R8 y regla G-U10 |
| Puso una leyenda fija para la escala del radar que no se entendía | Pedí un botón de información que la explique al tocarlo | Criterio AC-D6 |
| Diseñó una interfaz correcta pero sin impacto | Pedí que llamara la atención desde el primer minuto, con movimiento | Decisiones 0009 y 0010 |

**Cómo se rehízo el diseño**

Siete agentes revisaron el primer diseño en paralelo, cada uno con una especialidad: experiencia de uso, dirección de arte, movimiento, accesibilidad, viabilidad de efectos, recursos de diseño e inspiración visual. Con sus informes, tres agentes construyeron un prototipo interactivo cada uno, con datos reales y movimiento. Elegí usándolos, no leyendo descripciones.

**Cómo se revisó el andamiaje**

El primer bloque de código lo construyó un agente y lo revisó otro que no lo había escrito. El revisor sembró unas treinta violaciones en una copia para ver si las comprobaciones las detectaban. La mayoría sí; tres no: traducciones desactualizadas pasaban, la cobertura no veía un archivo sin tests y el reporte de errores quedaba mudo en release. También encontró un dato personal mío en el proyecto de iOS. Todo se corrigió antes de abrir el pull request.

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
