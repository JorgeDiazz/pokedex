# Matriz de trazabilidad

Generada por `tool/traceability.dart`. No se edita a mano: `tool/check.sh` la regenera y falla si quedó desactualizada.

Cruza cada [criterio de aceptación](../specs/01-acceptance.md) con los bloques del [plan](../specs/03-plan.md) que lo cubren. Para un bloque, la evidencia de un criterio es un test que lo nombra en su descripción (G-T2) y que vive donde el plan dice que viven los tests de ese bloque, o una fila en la [lista de verificación manual](manual-checklist.md). Un bloque se cierra cuando cada uno de sus criterios tiene una de las dos (AC-H5). Un test que nombra el criterio desde otro lugar se lista aparte y no es evidencia de sus bloques. Una fila manual cuenta desde que existe, pero mientras nadie haya hecho la comprobación el criterio sale como pendiente de verificación manual, tenga test o no. Una fila pospuesta es una comprobación que se dejó para después, y solo vale mientras los pendientes del [README](../README.md) nombran su criterio.

No lleva totales ni listas que crucen criterios: cambiarían con cada rama y dos ramas no podrían integrarse sin conflicto. Cada criterio tiene su sección, y una rama solo cambia las de los criterios que toca. Los totales los imprime `dart run tool/traceability.dart`.

### AC-L1

- **6. Datos**: con test
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/poke_api_test.dart](../packages/pokedex_data/test/src/poke_api_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart)
  - [test/app/app_scope_test.dart](../test/app/app_scope_test.dart)
  - [test/app/dependencies_test.dart](../test/app/dependencies_test.dart)

### AC-L2

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)
  - [packages/pokedex_domain/test/src/pokedex_entry_test.dart](../packages/pokedex_domain/test/src/pokedex_entry_test.dart)
  - [test/l10n/formatting_test.dart](../test/l10n/formatting_test.dart)

### AC-L3

- **6. Datos**: con test
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/mappers_test.dart](../packages/pokedex_data/test/src/mappers_test.dart)

### AC-L4

- **6. Datos**: con test
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/mappers_test.dart](../packages/pokedex_data/test/src/mappers_test.dart)

### AC-L5

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/placeholders_test.dart](../packages/app_ui/test/src/widgets/placeholders_test.dart)

### AC-L6

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

### AC-L7

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)
  - [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart)

### AC-L8

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/progress_rule_test.dart](../packages/app_ui/test/src/widgets/progress_rule_test.dart)
  - [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart)

### AC-L9

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

### AC-L10

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)
  - [test/pokedex/cubit/pokedex_state_test.dart](../test/pokedex/cubit/pokedex_state_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/list_footer_test.dart](../packages/app_ui/test/src/widgets/list_footer_test.dart)

### AC-L11

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/list_footer_test.dart](../packages/app_ui/test/src/widgets/list_footer_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)
  - [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart)

### AC-L12

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

### AC-L13

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/image_loader_test.dart](../packages/app_ui/test/src/widgets/image_loader_test.dart)
  - [packages/app_ui/test/src/widgets/placeholders_test.dart](../packages/app_ui/test/src/widgets/placeholders_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)

### AC-L14

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_platform_test.dart](../test/pokedex/view/pokedex_view_platform_test.dart)
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- **16. Datos del diseño**: con test
  - [test/pokedex/view/pokedex_view_platform_test.dart](../test/pokedex/view/pokedex_view_platform_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)
  - [test/platform/platform_io_test.dart](../test/platform/platform_io_test.dart)
  - [test/platform/platform_web_test.dart](../test/platform/platform_web_test.dart)

### AC-L15

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokedex/view/pokedex_view_types_test.dart](../test/pokedex/view/pokedex_view_types_test.dart)

- **16. Datos del diseño**: con test
  - [packages/app_ui/test/src/widgets/entry_row_types_test.dart](../packages/app_ui/test/src/widgets/entry_row_types_test.dart)
  - [packages/pokedex_data/test/src/design_data_test.dart](../packages/pokedex_data/test/src/design_data_test.dart)
  - [packages/pokedex_domain/test/src/design_data_test.dart](../packages/pokedex_domain/test/src/design_data_test.dart)
  - [test/pokedex/view/pokedex_view_types_test.dart](../test/pokedex/view/pokedex_view_types_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)
  - [packages/app_ui/test/src/widgets/masthead_test.dart](../packages/app_ui/test/src/widgets/masthead_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)
  - [packages/pokedex_domain/test/src/pokedex_entry_test.dart](../packages/pokedex_domain/test/src/pokedex_entry_test.dart)
  - [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart)
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

### AC-D1

- **7. Cubits**: con test
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_state_test.dart](../test/pokemon_detail/cubit/pokemon_detail_state_test.dart)

- **9. Pantallas**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/detail_data_test.dart](../packages/app_ui/test/src/widgets/detail_data_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_domain/test/src/pokemon_detail_test.dart](../packages/pokedex_domain/test/src/pokemon_detail_test.dart)
  - [test/app/app_scope_test.dart](../test/app/app_scope_test.dart)
  - [test/app/dependencies_test.dart](../test/app/dependencies_test.dart)
  - [test/app/pokemon_detail_scope_test.dart](../test/app/pokemon_detail_scope_test.dart)

### AC-D2

- **7. Cubits**: con test
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_state_test.dart](../test/pokemon_detail/cubit/pokemon_detail_state_test.dart)

- **9. Pantallas**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/placeholders_test.dart](../packages/app_ui/test/src/widgets/placeholders_test.dart)

### AC-D3

- **7. Cubits**: con test
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_state_test.dart](../test/pokemon_detail/cubit/pokemon_detail_state_test.dart)

- **9. Pantallas**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [test/app/routes_test.dart](../test/app/routes_test.dart)
  - [test/app/view/pokedex_page_guidelines_test.dart](../test/app/view/pokedex_page_guidelines_test.dart)

### AC-D4

- **10. Navegación y dos paneles**: con test
  - [test/app/routes_test.dart](../test/app/routes_test.dart)

### AC-D5

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

### AC-D6

- **9. Pantallas**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/info_tip_test.dart](../packages/app_ui/test/src/widgets/info_tip_test.dart)
  - [packages/app_ui/test/src/widgets/segmented_switch_test.dart](../packages/app_ui/test/src/widgets/segmented_switch_test.dart)
  - [packages/app_ui/test/src/widgets/stat_bar_test.dart](../packages/app_ui/test/src/widgets/stat_bar_test.dart)
  - [packages/app_ui/test/src/widgets/stat_radar_test.dart](../packages/app_ui/test/src/widgets/stat_radar_test.dart)
  - [packages/pokedex_domain/test/src/pokemon_detail_test.dart](../packages/pokedex_domain/test/src/pokemon_detail_test.dart)

### AC-D7

- **9. Pantallas**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_state_test.dart](../test/pokemon_detail/cubit/pokemon_detail_state_test.dart)

### AC-D8

- **16. Datos del diseño**: con test
  - [packages/pokedex_data/test/src/design_data_test.dart](../packages/pokedex_data/test/src/design_data_test.dart)
  - [packages/pokedex_domain/test/src/design_data_test.dart](../packages/pokedex_domain/test/src/design_data_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_hidden_ability_test.dart](../test/pokemon_detail/view/pokemon_detail_view_hidden_ability_test.dart)

### AC-O1

- **7. Cubits**: con test
  - [test/connection/cubit/connection_cubit_test.dart](../test/connection/cubit/connection_cubit_test.dart)
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/connection/view/connection_banner_test.dart](../test/connection/view/connection_banner_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/connection_notice_test.dart](../packages/app_ui/test/src/widgets/connection_notice_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [test/app/app_scope_test.dart](../test/app/app_scope_test.dart)
  - [test/app/connectivity_monitor_test.dart](../test/app/connectivity_monitor_test.dart)
  - [test/app/dependencies_test.dart](../test/app/dependencies_test.dart)

### AC-O2

- **7. Cubits**: con test
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

### AC-O3

- **7. Cubits**: con test
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

### AC-O4

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- **13. Web sin conexión**: verificado a mano

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)

### AC-O5

- **6. Datos**: con test
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)

### AC-O6

- **6. Datos**: con test
  - [packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart](../packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)

- **16. Datos del diseño**: con test
  - [packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart](../packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart)
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

### AC-O7

- **6. Datos**: con test
  - [packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart](../packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart)
  - [packages/pokedex_data/test/drift/pokedex/migration_test.dart](../packages/pokedex_data/test/drift/pokedex/migration_test.dart)

- **16. Datos del diseño**: con test
  - [packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart](../packages/pokedex_data/test/drift/pokedex/migration_from_v1_test.dart)

### AC-O8

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

### AC-O9

- **6. Datos**: con test
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)

### AC-O10

- **7. Cubits**: con test
  - [test/connection/cubit/connection_cubit_test.dart](../test/connection/cubit/connection_cubit_test.dart)
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/image_loader_test.dart](../packages/app_ui/test/src/widgets/image_loader_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_domain/test/src/network_attempt_test.dart](../packages/pokedex_domain/test/src/network_attempt_test.dart)
  - [test/app/app_scope_test.dart](../test/app/app_scope_test.dart)
  - [test/app/connectivity_monitor_test.dart](../test/app/connectivity_monitor_test.dart)
  - [test/app/dependencies_test.dart](../test/app/dependencies_test.dart)
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

### AC-O11

- **13. Web sin conexión**: con test y verificado a mano
  - [test/tool/check_hosting_test.dart](../test/tool/check_hosting_test.dart)
  - [test/web/service_worker_test.dart](../test/web/service_worker_test.dart)
  - [test/web/service_worker_web_test.dart](../test/web/service_worker_web_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [test/platform/web_database_files_test.dart](../test/platform/web_database_files_test.dart)

### AC-O12

- **6. Datos**: con test
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/database_test.dart](../packages/pokedex_data/test/src/database_test.dart)

### AC-S1

- **7. Cubits**: con test
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)
  - [test/pokedex/cubit/pokedex_state_test.dart](../test/pokedex/cubit/pokedex_state_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

### AC-S2

- **7. Cubits**: con test
  - [test/connection/cubit/connection_cubit_test.dart](../test/connection/cubit/connection_cubit_test.dart)
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

### AC-R1

- **1. Andamiaje**: con test
  - [test/app/bootstrap_test.dart](../test/app/bootstrap_test.dart)
  - [test/main_test.dart](../test/main_test.dart)

### AC-R2

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

### AC-R3

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/cover_test.dart](../packages/app_ui/test/src/widgets/cover_test.dart)
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)

### AC-R4

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

### AC-R5

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)
  - [packages/app_ui/test/src/widgets/pressable_test.dart](../packages/app_ui/test/src/widgets/pressable_test.dart)
  - [packages/app_ui/test/src/widgets/segmented_switch_test.dart](../packages/app_ui/test/src/widgets/segmented_switch_test.dart)

### AC-R6

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)
  - [packages/app_ui/test/src/widgets/pressable_test.dart](../packages/app_ui/test/src/widgets/pressable_test.dart)

### AC-R7

- **10. Navegación y dos paneles**: con test
  - [test/app/view/app_test.dart](../test/app/view/app_test.dart)
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

### AC-R8

- **9. Pantallas**: con test
  - [test/connection/view/connection_banner_guidelines_test.dart](../test/connection/view/connection_banner_guidelines_test.dart)
  - [test/pokedex/view/pokedex_view_guidelines_test.dart](../test/pokedex/view/pokedex_view_guidelines_test.dart)
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_artwork_test.dart](../test/pokemon_detail/view/pokemon_detail_view_artwork_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_guidelines_test.dart](../test/pokemon_detail/view/pokemon_detail_view_guidelines_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- **16. Datos del diseño**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_artwork_test.dart](../test/pokemon_detail/view/pokemon_detail_view_artwork_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/previews/gallery_fonts_test.dart](../packages/app_ui/test/src/previews/gallery_fonts_test.dart)
  - [packages/app_ui/test/src/previews/gallery_test.dart](../packages/app_ui/test/src/previews/gallery_test.dart)
  - [packages/app_ui/test/src/theme/app_theme_test.dart](../packages/app_ui/test/src/theme/app_theme_test.dart)
  - [packages/app_ui/test/src/tokens/app_colors_test.dart](../packages/app_ui/test/src/tokens/app_colors_test.dart)
  - [packages/app_ui/test/src/tokens/app_density_test.dart](../packages/app_ui/test/src/tokens/app_density_test.dart)
  - [packages/app_ui/test/src/tokens/app_typography_test.dart](../packages/app_ui/test/src/tokens/app_typography_test.dart)
  - [packages/app_ui/test/src/widgets/app_button_test.dart](../packages/app_ui/test/src/widgets/app_button_test.dart)
  - [packages/app_ui/test/src/widgets/connection_notice_test.dart](../packages/app_ui/test/src/widgets/connection_notice_test.dart)
  - [packages/app_ui/test/src/widgets/cover_test.dart](../packages/app_ui/test/src/widgets/cover_test.dart)
  - [packages/app_ui/test/src/widgets/detail_data_test.dart](../packages/app_ui/test/src/widgets/detail_data_test.dart)
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)
  - [packages/app_ui/test/src/widgets/fit_text_test.dart](../packages/app_ui/test/src/widgets/fit_text_test.dart)
  - [packages/app_ui/test/src/widgets/info_tip_test.dart](../packages/app_ui/test/src/widgets/info_tip_test.dart)
  - [packages/app_ui/test/src/widgets/list_footer_test.dart](../packages/app_ui/test/src/widgets/list_footer_test.dart)
  - [packages/app_ui/test/src/widgets/masthead_test.dart](../packages/app_ui/test/src/widgets/masthead_test.dart)
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)
  - [packages/app_ui/test/src/widgets/pressable_test.dart](../packages/app_ui/test/src/widgets/pressable_test.dart)
  - [packages/app_ui/test/src/widgets/segmented_switch_test.dart](../packages/app_ui/test/src/widgets/segmented_switch_test.dart)
  - [packages/app_ui/test/src/widgets/stat_bar_test.dart](../packages/app_ui/test/src/widgets/stat_bar_test.dart)
  - [packages/app_ui/test/src/widgets/stat_radar_fonts_test.dart](../packages/app_ui/test/src/widgets/stat_radar_fonts_test.dart)
  - [packages/app_ui/test/src/widgets/stat_radar_test.dart](../packages/app_ui/test/src/widgets/stat_radar_test.dart)
  - [packages/app_ui/test/src/widgets/state_block_test.dart](../packages/app_ui/test/src/widgets/state_block_test.dart)
  - [test/app/view/pokedex_page_guidelines_test.dart](../test/app/view/pokedex_page_guidelines_test.dart)
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)
  - [test/helpers/screen_checks_test.dart](../test/helpers/screen_checks_test.dart)

### AC-R9

- **9. Pantallas**: con test
  - [test/connection/view/connection_banner_test.dart](../test/connection/view/connection_banner_test.dart)
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/connection_notice_test.dart](../packages/app_ui/test/src/widgets/connection_notice_test.dart)
  - [packages/app_ui/test/src/widgets/list_footer_test.dart](../packages/app_ui/test/src/widgets/list_footer_test.dart)
  - [packages/app_ui/test/src/widgets/placeholders_test.dart](../packages/app_ui/test/src/widgets/placeholders_test.dart)
  - [packages/app_ui/test/src/widgets/state_block_test.dart](../packages/app_ui/test/src/widgets/state_block_test.dart)

### AC-R10

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

### AC-U1

- **8. Sistema de diseño**: con test
  - [packages/app_ui/test/src/theme/app_theme_test.dart](../packages/app_ui/test/src/theme/app_theme_test.dart)
  - [packages/app_ui/test/src/tokens/app_colors_test.dart](../packages/app_ui/test/src/tokens/app_colors_test.dart)
  - [packages/app_ui/test/src/tokens/app_type_palette_test.dart](../packages/app_ui/test/src/tokens/app_type_palette_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [test/app/view/app_test.dart](../test/app/view/app_test.dart)

### AC-U2

- **12. Plataforma**: con test
  - [test/platform/app_identity_test.dart](../test/platform/app_identity_test.dart)
  - [test/tool/icons_test.dart](../test/tool/icons_test.dart)

### AC-U3

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/state_block_test.dart](../packages/app_ui/test/src/widgets/state_block_test.dart)

### AC-U4

- **8. Sistema de diseño**: con test
  - [packages/app_ui/test/src/theme/app_theme_test.dart](../packages/app_ui/test/src/theme/app_theme_test.dart)
  - [packages/app_ui/test/src/tokens/app_colors_test.dart](../packages/app_ui/test/src/tokens/app_colors_test.dart)
  - [packages/app_ui/test/src/tokens/app_type_palette_test.dart](../packages/app_ui/test/src/tokens/app_type_palette_test.dart)
  - [packages/app_ui/test/src/widgets/detail_data_test.dart](../packages/app_ui/test/src/widgets/detail_data_test.dart)
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)

### AC-M1

- **10. Navegación y dos paneles**: con test
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)
  - [packages/app_ui/test/src/widgets/sprite_flight_test.dart](../packages/app_ui/test/src/widgets/sprite_flight_test.dart)

### AC-M2

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)
  - [packages/app_ui/test/src/widgets/stat_bar_test.dart](../packages/app_ui/test/src/widgets/stat_bar_test.dart)
  - [packages/app_ui/test/src/widgets/stat_radar_test.dart](../packages/app_ui/test/src/widgets/stat_radar_test.dart)

### AC-M3

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/tokens/app_motion_test.dart](../packages/app_ui/test/src/tokens/app_motion_test.dart)

### AC-M4

- **8. Sistema de diseño**: con test
  - [packages/app_ui/test/architecture/literals_test.dart](../packages/app_ui/test/architecture/literals_test.dart)
  - [packages/app_ui/test/src/previews/gallery_test.dart](../packages/app_ui/test/src/previews/gallery_test.dart)
  - [packages/app_ui/test/src/theme/app_theme_test.dart](../packages/app_ui/test/src/theme/app_theme_test.dart)
  - [packages/app_ui/test/src/tokens/app_motion_test.dart](../packages/app_ui/test/src/tokens/app_motion_test.dart)
  - [packages/app_ui/test/src/widgets/app_button_test.dart](../packages/app_ui/test/src/widgets/app_button_test.dart)
  - [packages/app_ui/test/src/widgets/connection_notice_test.dart](../packages/app_ui/test/src/widgets/connection_notice_test.dart)
  - [packages/app_ui/test/src/widgets/entrance_test.dart](../packages/app_ui/test/src/widgets/entrance_test.dart)
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)
  - [packages/app_ui/test/src/widgets/info_tip_test.dart](../packages/app_ui/test/src/widgets/info_tip_test.dart)
  - [packages/app_ui/test/src/widgets/masthead_test.dart](../packages/app_ui/test/src/widgets/masthead_test.dart)
  - [packages/app_ui/test/src/widgets/placeholders_test.dart](../packages/app_ui/test/src/widgets/placeholders_test.dart)
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)
  - [packages/app_ui/test/src/widgets/pressable_test.dart](../packages/app_ui/test/src/widgets/pressable_test.dart)
  - [packages/app_ui/test/src/widgets/progress_rule_test.dart](../packages/app_ui/test/src/widgets/progress_rule_test.dart)
  - [packages/app_ui/test/src/widgets/stat_bar_test.dart](../packages/app_ui/test/src/widgets/stat_bar_test.dart)
  - [packages/app_ui/test/src/widgets/state_block_test.dart](../packages/app_ui/test/src/widgets/state_block_test.dart)

### AC-M5

- **8. Sistema de diseño**: con test
  - [packages/app_ui/test/src/tokens/app_motion_test.dart](../packages/app_ui/test/src/tokens/app_motion_test.dart)
  - [packages/app_ui/test/src/widgets/app_button_test.dart](../packages/app_ui/test/src/widgets/app_button_test.dart)
  - [packages/app_ui/test/src/widgets/connection_notice_test.dart](../packages/app_ui/test/src/widgets/connection_notice_test.dart)
  - [packages/app_ui/test/src/widgets/entrance_test.dart](../packages/app_ui/test/src/widgets/entrance_test.dart)
  - [packages/app_ui/test/src/widgets/entry_row_test.dart](../packages/app_ui/test/src/widgets/entry_row_test.dart)
  - [packages/app_ui/test/src/widgets/masthead_test.dart](../packages/app_ui/test/src/widgets/masthead_test.dart)
  - [packages/app_ui/test/src/widgets/placeholders_test.dart](../packages/app_ui/test/src/widgets/placeholders_test.dart)
  - [packages/app_ui/test/src/widgets/poster_test.dart](../packages/app_ui/test/src/widgets/poster_test.dart)
  - [packages/app_ui/test/src/widgets/pressable_test.dart](../packages/app_ui/test/src/widgets/pressable_test.dart)
  - [packages/app_ui/test/src/widgets/stat_bar_test.dart](../packages/app_ui/test/src/widgets/stat_bar_test.dart)
  - [packages/app_ui/test/src/widgets/stat_radar_test.dart](../packages/app_ui/test/src/widgets/stat_radar_test.dart)
  - [packages/app_ui/test/src/widgets/state_block_test.dart](../packages/app_ui/test/src/widgets/state_block_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [test/app/view/pokedex_page_test.dart](../test/app/view/pokedex_page_test.dart)
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

### AC-M6

- **14. Punta a punta y calidad**: con test y pospuesto
  - [integration_test/motion_performance_test.dart](../integration_test/motion_performance_test.dart)

### AC-M7

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

### AC-I1

- **9. Pantallas**: con test
  - [test/pokedex/view/pokedex_view_test.dart](../test/pokedex/view/pokedex_view_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [test/app/view/app_test.dart](../test/app/view/app_test.dart)
  - [test/l10n/fonts_test.dart](../test/l10n/fonts_test.dart)
  - [test/l10n/l10n_test.dart](../test/l10n/l10n_test.dart)

### AC-I2

- **9. Pantallas**: con test
  - [test/pokemon_detail/view/pokemon_detail_view_test.dart](../test/pokemon_detail/view/pokemon_detail_view_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [test/l10n/formatting_test.dart](../test/l10n/formatting_test.dart)

### AC-N1

- **6. Datos**: con test
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/poke_api_test.dart](../packages/pokedex_data/test/src/poke_api_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_domain/test/src/cancellation_signal_test.dart](../packages/pokedex_domain/test/src/cancellation_signal_test.dart)
  - [test/app/pokemon_detail_scope_test.dart](../test/app/pokemon_detail_scope_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

### AC-N2

- **5. Dominio**: con test
  - [packages/pokedex_domain/test/src/pokedex_failure_test.dart](../packages/pokedex_domain/test/src/pokedex_failure_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [packages/pokedex_data/test/src/mappers_test.dart](../packages/pokedex_data/test/src/mappers_test.dart)
  - [packages/pokedex_data/test/src/poke_api_test.dart](../packages/pokedex_data/test/src/poke_api_test.dart)
  - [test/l10n/formatting_test.dart](../test/l10n/formatting_test.dart)

### AC-N3

- **12. Plataforma**: con test
  - [test/platform/android_manifest_test.dart](../test/platform/android_manifest_test.dart)

### AC-N4

- **7. Cubits**: con test
  - [test/connection/cubit/connection_cubit_test.dart](../test/connection/cubit/connection_cubit_test.dart)
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [test/app/connectivity_monitor_test.dart](../test/app/connectivity_monitor_test.dart)

### AC-N5

- **1. Andamiaje**: con test
  - [test/app/bootstrap_test.dart](../test/app/bootstrap_test.dart)
  - [test/app/error_reporting_test.dart](../test/app/error_reporting_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/app_ui/test/src/widgets/connection_notice_test.dart](../packages/app_ui/test/src/widgets/connection_notice_test.dart)
  - [packages/app_ui/test/src/widgets/image_loader_test.dart](../packages/app_ui/test/src/widgets/image_loader_test.dart)
  - [packages/pokedex_data/test/src/cached_pokemon_repository_test.dart](../packages/pokedex_data/test/src/cached_pokemon_repository_test.dart)
  - [test/app/app_scope_test.dart](../test/app/app_scope_test.dart)
  - [test/app/dependencies_test.dart](../test/app/dependencies_test.dart)
  - [test/app/view/app_test.dart](../test/app/view/app_test.dart)
  - [test/connection/cubit/connection_cubit_test.dart](../test/connection/cubit/connection_cubit_test.dart)
  - [test/connection/view/connection_banner_test.dart](../test/connection/view/connection_banner_test.dart)
  - [test/pokedex/cubit/pokedex_cubit_test.dart](../test/pokedex/cubit/pokedex_cubit_test.dart)
  - [test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart](../test/pokemon_detail/cubit/pokemon_detail_cubit_test.dart)

### AC-E1

- **15. Entrega**: verificado a mano

### AC-E2

- **15. Entrega**: verificado a mano

### AC-E3

- **1. Andamiaje**: verificado a mano

### AC-E4

- **11. Golden de pantallas**: con test
  - [test/app/view/pokedex_page_golden_test.dart](../test/app/view/pokedex_page_golden_test.dart)
  - [test/pokedex/view/pokedex_view_golden_test.dart](../test/pokedex/view/pokedex_view_golden_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_golden_test.dart](../test/pokemon_detail/view/pokemon_detail_view_golden_test.dart)

### AC-E5

- **1. Andamiaje**: con test
  - [test/tool/commit_messages_test.dart](../test/tool/commit_messages_test.dart)

### AC-E6

- **2. Entrega continua**: verificado a mano

### AC-E7

- **8. Sistema de diseño**: con test
  - [packages/app_ui/test/src/previews/gallery_test.dart](../packages/app_ui/test/src/previews/gallery_test.dart)

- **9. Pantallas**: con test
  - [test/connection/view/connection_banner_preview_test.dart](../test/connection/view/connection_banner_preview_test.dart)
  - [test/pokedex/view/pokedex_view_preview_test.dart](../test/pokedex/view/pokedex_view_preview_test.dart)
  - [test/pokemon_detail/view/pokemon_detail_view_preview_test.dart](../test/pokemon_detail/view/pokemon_detail_view_preview_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [packages/pokedex_domain/test/src/preview_pokedex_test.dart](../packages/pokedex_domain/test/src/preview_pokedex_test.dart)
  - [test/app/view/pokedex_page_preview_test.dart](../test/app/view/pokedex_page_preview_test.dart)

### AC-E8

- **14. Punta a punta y calidad**: con test y verificado a mano
  - [test/tool/mutation_test.dart](../test/tool/mutation_test.dart)

### AC-E9

- **15. Entrega**: verificado a mano

### AC-E10

- **14. Punta a punta y calidad**: con test y pendiente de verificación manual
  - [integration_test/app_test.dart](../integration_test/app_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [test/tool/check_test.dart](../test/tool/check_test.dart)

### AC-E11

- **1. Andamiaje**: con test
  - [test/tool/coverage_gate_test.dart](../test/tool/coverage_gate_test.dart)

### AC-E12

- **2. Entrega continua**: con test y pospuesto
  - [test/tool/deploy_preview_test.dart](../test/tool/deploy_preview_test.dart)
  - [test/tool/setup_deploy_identity_test.dart](../test/tool/setup_deploy_identity_test.dart)

- También lo nombran, desde fuera de sus bloques:
  - [test/tool/check_hosting_test.dart](../test/tool/check_hosting_test.dart)

### AC-E13

- **1. Andamiaje**: verificado a mano

### AC-H1

- **3. Harness de IA**: con test y verificado a mano
  - [test/tool/agent_instructions_test.dart](../test/tool/agent_instructions_test.dart)

### AC-H2

- **3. Harness de IA**: pendiente de verificación manual

- **6. Datos**: verificado a mano

- **11. Golden de pantallas**: verificado a mano

### AC-H3

- **3. Harness de IA**: con test
  - [test/harness/hooks_test.dart](../test/harness/hooks_test.dart)
  - [test/tool/editable_test.dart](../test/tool/editable_test.dart)

### AC-H4

- **3. Harness de IA**: con test y verificado a mano
  - [test/tool/review_copy_test.dart](../test/tool/review_copy_test.dart)

### AC-H5

- **3. Harness de IA**: con test
  - [test/tool/traceability_test.dart](../test/tool/traceability_test.dart)

### AC-H6

- **3. Harness de IA**: verificado a mano

### AC-H7

- **3. Harness de IA**: verificado a mano

- **15. Entrega**: verificado a mano

### AC-H8

- **3. Harness de IA**: pospuesto
