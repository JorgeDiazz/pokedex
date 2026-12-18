# Matriz de trazabilidad

Generada por `tool/traceability.dart`. No se edita a mano: `tool/check.sh` la regenera y falla si quedó desactualizada.

Cruza cada [criterio de aceptación](../specs/01-acceptance.md) con los tests que lo nombran en su descripción (G-T2), con la [lista de verificación manual](manual-checklist.md) y con los bloques del [plan](../specs/03-plan.md). Un criterio necesita un test o una fila en la lista manual cuando se cierra el último bloque que lo cubre; hasta entonces sale como pendiente (AC-H5). Una fila de la lista manual cuenta como evidencia desde que existe, porque algunas comprobaciones solo se pueden hacer más adelante, pero mientras nadie la haya hecho el criterio sale como pendiente de verificación manual, tenga test o no.

De 84 criterios, 23 tienen test y 4 están verificados a mano. 4 esperan su verificación manual: AC-H2, AC-H4, AC-H6 y AC-H8. 55 siguen pendientes, porque les queda algún bloque abierto, y a 0 les falta evidencia.

| Criterio | Bloque | Estado | Tests |
|---|---|---|---|
| AC-L1 | 6. Datos | Con test | [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart) |
| AC-L2 | 9. Pantallas | Con test | [packages/pokedex_domain/test/src/pokedex_entry_test.dart](../packages/pokedex_domain/test/src/pokedex_entry_test.dart) |
| AC-L3 | 6. Datos | Pendiente | |
| AC-L4 | 6. Datos | Pendiente | |
| AC-L5 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-L6 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-L7 | 7. Cubits<br>9. Pantallas | Con test | [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart) |
| AC-L8 | 7. Cubits<br>9. Pantallas | Con test | [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart) |
| AC-L9 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-L10 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-L11 | 7. Cubits<br>9. Pantallas | Con test | [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart) |
| AC-L12 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-L13 | 9. Pantallas | Pendiente | |
| AC-L14 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-L15 | 9. Pantallas | Con test | [packages/pokedex_domain/test/src/pokedex_entry_test.dart](../packages/pokedex_domain/test/src/pokedex_entry_test.dart)<br>[packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart) |
| AC-D1 | 7. Cubits<br>9. Pantallas | Con test | [packages/pokedex_domain/test/src/pokemon_detail_test.dart](../packages/pokedex_domain/test/src/pokemon_detail_test.dart) |
| AC-D2 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-D3 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-D4 | 10. Navegación y dos paneles | Con test | [test/app/routes_test.dart](../test/app/routes_test.dart) |
| AC-D5 | 10. Navegación y dos paneles | Pendiente | |
| AC-D6 | 9. Pantallas | Con test | [packages/pokedex_domain/test/src/pokemon_detail_test.dart](../packages/pokedex_domain/test/src/pokemon_detail_test.dart) |
| AC-D7 | 9. Pantallas | Pendiente | |
| AC-O1 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-O2 | 7. Cubits | Pendiente | |
| AC-O3 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-O4 | 9. Pantallas<br>13. Web sin conexión | Pendiente | |
| AC-O5 | 6. Datos | Pendiente | |
| AC-O6 | 6. Datos | Con test | [packages/pokedex_domain/test/src/pokedex_listing_test.dart](../packages/pokedex_domain/test/src/pokedex_listing_test.dart) |
| AC-O7 | 6. Datos | Pendiente | |
| AC-O8 | 7. Cubits<br>9. Pantallas | Pendiente | |
| AC-O9 | 6. Datos | Pendiente | |
| AC-O10 | 7. Cubits | Pendiente | |
| AC-O11 | 13. Web sin conexión | Pendiente | |
| AC-O12 | 6. Datos | Pendiente | |
| AC-S1 | 7. Cubits | Pendiente | |
| AC-S2 | 7. Cubits | Pendiente | |
| AC-R1 | 1. Andamiaje | Con test | [test/main_test.dart](../test/main_test.dart) |
| AC-R2 | 10. Navegación y dos paneles | Pendiente | |
| AC-R3 | 10. Navegación y dos paneles | Pendiente | |
| AC-R4 | 10. Navegación y dos paneles | Pendiente | |
| AC-R5 | 10. Navegación y dos paneles | Pendiente | |
| AC-R6 | 10. Navegación y dos paneles | Pendiente | |
| AC-R7 | 10. Navegación y dos paneles | Con test | [test/app/view/app_test.dart](../test/app/view/app_test.dart) |
| AC-R8 | 9. Pantallas | Pendiente | |
| AC-R9 | 9. Pantallas | Pendiente | |
| AC-U1 | 8. Sistema de diseño | Con test | [packages/app_ui/test/src/app_theme_test.dart](../packages/app_ui/test/src/app_theme_test.dart)<br>[test/app/view/app_test.dart](../test/app/view/app_test.dart) |
| AC-U2 | 12. Plataforma | Pendiente | |
| AC-U3 | 9. Pantallas | Pendiente | |
| AC-U4 | 8. Sistema de diseño | Pendiente | |
| AC-M1 | 10. Navegación y dos paneles | Pendiente | |
| AC-M2 | 9. Pantallas | Pendiente | |
| AC-M3 | 9. Pantallas | Pendiente | |
| AC-M4 | 8. Sistema de diseño | Pendiente | |
| AC-M5 | 8. Sistema de diseño | Pendiente | |
| AC-M6 | 14. Punta a punta y calidad | Pendiente | |
| AC-M7 | 9. Pantallas | Pendiente | |
| AC-I1 | 9. Pantallas | Con test | [test/app/view/app_test.dart](../test/app/view/app_test.dart)<br>[test/l10n/l10n_test.dart](../test/l10n/l10n_test.dart) |
| AC-I2 | 9. Pantallas | Pendiente | |
| AC-N1 | 6. Datos | Con test | [packages/pokedex_domain/test/src/cancellation_signal_test.dart](../packages/pokedex_domain/test/src/cancellation_signal_test.dart) |
| AC-N2 | 5. Dominio | Con test | [packages/pokedex_domain/test/src/pokedex_failure_test.dart](../packages/pokedex_domain/test/src/pokedex_failure_test.dart) |
| AC-N3 | 12. Plataforma | Pendiente | |
| AC-N4 | 7. Cubits | Pendiente | |
| AC-N5 | 1. Andamiaje | Con test | [test/app/bootstrap_test.dart](../test/app/bootstrap_test.dart)<br>[test/app/error_reporting_test.dart](../test/app/error_reporting_test.dart) |
| AC-E1 | 15. Entrega | Pendiente | |
| AC-E2 | 15. Entrega | Pendiente | |
| AC-E3 | 1. Andamiaje | Verificado a mano | |
| AC-E4 | 11. Golden de pantallas | Pendiente | |
| AC-E5 | 1. Andamiaje | Con test | [test/tool/commit_messages_test.dart](../test/tool/commit_messages_test.dart) |
| AC-E6 | 2. Entrega continua | Pendiente | |
| AC-E7 | 8. Sistema de diseño<br>9. Pantallas | Pendiente | |
| AC-E8 | 14. Punta a punta y calidad | Pendiente | |
| AC-E9 | 15. Entrega | Pendiente | |
| AC-E10 | 14. Punta a punta y calidad | Pendiente | |
| AC-E11 | 1. Andamiaje | Con test | [test/tool/coverage_gate_test.dart](../test/tool/coverage_gate_test.dart) |
| AC-E12 | 2. Entrega continua | Pendiente | |
| AC-E13 | 1. Andamiaje | Verificado a mano | |
| AC-H1 | 3. Harness de IA | Con test y verificado a mano | [test/tool/agent_instructions_test.dart](../test/tool/agent_instructions_test.dart) |
| AC-H2 | 3. Harness de IA<br>6. Datos<br>11. Golden de pantallas | Pendiente de verificación manual | |
| AC-H3 | 3. Harness de IA | Con test | [test/harness/hooks_test.dart](../test/harness/hooks_test.dart)<br>[test/tool/editable_test.dart](../test/tool/editable_test.dart) |
| AC-H4 | 3. Harness de IA | Con test y pendiente de verificación manual | [test/tool/review_copy_test.dart](../test/tool/review_copy_test.dart) |
| AC-H5 | 3. Harness de IA | Con test | [test/tool/traceability_test.dart](../test/tool/traceability_test.dart) |
| AC-H6 | 3. Harness de IA | Pendiente de verificación manual | |
| AC-H7 | 3. Harness de IA<br>15. Entrega | Verificado a mano | |
| AC-H8 | 3. Harness de IA | Pendiente de verificación manual | |
