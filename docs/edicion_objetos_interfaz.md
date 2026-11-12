# Objetos, equipo y pantallas editables

| Quiero cambiar | Archivo que abro en Godot |
| --- | --- |
| Icono, precio, ranura, daño y bonificaciones de un tipo de objeto | Su ficha en `data/items/*.tres` |
| Durabilidad máxima y nivel de mejora inicial de las copias nuevas | La misma ficha, grupo «Estado inicial de cada pieza» |
| Aspecto común de una casilla: marco, icono y cantidad | `scenes/ui/casilla_objeto.tscn` |
| Posiciones de las 24 casillas y los 8 espacios de equipo | `scenes/ui/inventory_screen.tscn` |
| Distribución del mercado y cantidad mínima de casillas | `scenes/ui/pantalla_mercado.tscn` |
| Botones y distribución de pausa | `scenes/ui/menu_pausa.tscn` |
| Pantalla y botones al morir | `scenes/ui/menu_muerte.tscn` |
| Botones de las tres partidas y confirmación | `scenes/ui/selector_partidas.tscn` |
| Estilo compartido de botones y paneles de esos dos menús | `scenes/ui/estilo_menu.tres` |

Las pantallas se ocultan al ejecutar, pero se ven al abrir sus escenas en el editor. Para alterar el interior de una casilla para todo el juego, abrir su escena original; para ubicarla, mover la instancia dentro de la pantalla.

## Recorrido de los datos

Una ficha `.tres` define el tipo de objeto. El almacén (`scripts/almacen_objetos.gd`) mantiene las cantidades apilables y las piezas individuales en memoria. Cada pieza no apilable conserva su `instance_id`, durabilidad y nivel de mejora al equipar, desequipar, vender, recomprar y cargar.

`InventoryComponent` administra la mochila; `EquipmentComponent`, las ranuras; `MerchantInventoryComponent`, el stock y el saldo del comerciante. Los tres preparan sus cambios, guardan las secciones juntas y recién después actualizan sus datos y emiten señales. Si el guardado se rechaza, la operación devuelve `false` y conserva el estado anterior.

Las partidas antiguas con cantidades de armas y armaduras se convierten en piezas independientes al cargar. La conversión se conserva al guardar la partida o realizar una operación. Las fichas e identificadores de tipo existentes se mantienen.

**Durabilidad y nivel de mejora son datos preparados para futuras mecánicas.** Todavía no desgastan objetos ni modifican daño o defensa automáticamente. En código, `actualizar_estado_pieza(uid, durabilidad, nivel_mejora)` cambia la pieza de la mochila que corresponda.

La regla de combate vive en `scripts/calculo_combate.gd`: daño base + atributo × escalado − (armadura del defensor + agilidad del defensor − agilidad del atacante), con resultado mínimo cero.

## Comprobaciones

`tools/comprobar_mejoras_estructura.gd` verifica fórmula de combate, progreso sin puerta, migración, piezas distintas, capacidad, intercambios, cancelación de operaciones, guardado/carga, escenas de interfaz y transiciones. Sus pruebas exigen APPDATA y LOCALAPPDATA temporales cuyo directorio contenga `equilibrio_pruebas_`, para proteger las partidas reales.

## Muerte y recarga del nivel

Nahui emite la señal `murio` una sola vez. El controlador de flujo pausa el mundo y abre `menu_muerte.tscn`, con el mismo tema de pausa. Ofrece «Recargar nivel» y «Volver al menú principal». La recarga desde pausa y la tecla de reinicio mientras Nahui está muerto usan la misma operación.

Al entrar al nivel se conserva una copia del estado inicial de la partida activa. Incluye personaje, identidades de objetos, equipo, recursos, misiones, afinidades y datos de comerciantes. Recargar restaura esa copia y reconstruye la escena completa. Las escrituras del personaje saliente se suspenden hasta que termine de cargar el nivel nuevo, para evitar que sobrescriban la restauración.

Las recargas repetidas usan la misma entrada. Cargar una ranura manual establece una nueva entrada. Las ranuras manuales se conservan al recargar y al volver al menú principal.

`tools/comprobar_muerte_recarga.gd` verifica este recorrido con datos temporales aislados: pausa, muerte en tienda y templo, restauración de personaje y escenario, recargas repetidas, cambio al menú y carga de otra ranura.
