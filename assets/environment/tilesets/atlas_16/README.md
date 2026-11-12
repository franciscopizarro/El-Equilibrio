# Atlas manuales de 16 × 16 px

Las texturas existentes se dividieron en piezas de **16 × 16 píxeles**, sin reducir su resolución. Cada fragmento ocupa una celda del atlas y se puede elegir por separado o mediante una selección rectangular, como en el atlas manual del valle.

## Dónde aparecen en Godot

El recurso `assets/environment/tilesets/valle_manual_tileset.tres`, que ya usa el terreno editable del valle, incluye ahora estas fuentes adicionales:

| ID | Fuente | Piezas |
| --- | --- | --- |
| 6 | Templo - Piedra (16 px) | 64 |
| 7 | Templo - Ornamentado (16 px) | 256 |
| 8 | Templo - Enredaderas (16 px) | 256 |
| 9 | Selva - Tierra y raices (16 px) | 256 |
| 10 | Templo - Adornos (16 px) | 249 |

Las fuentes anteriores conservan sus IDs, texturas, tamaños y coordenadas. Las celdas ya pintadas siguen apuntando a las mismas piezas.

## Recursos independientes

`templo_selva_atlas_16.tres` reúne las cinco fuentes nuevas. Puede asignarse directamente a otro `TileMapLayer`. También hay un `.tres` individual por textura, terminado en `_atlas_16.tres`.

Seleccionar la fuente desde **Fuentes de Tile** y pintar desde el atlas. Para colocar una columna, cornisa o adorno entero, seleccionar su conjunto de cuadrados con un rectángulo y estamparlo en el mapa. Los cuadrados completamente transparentes se omiten.

Estos recursos usan selección manual; no trasladan las reglas automáticas de los bloques de 64 px a los fragmentos de 16 px. Las nuevas fuentes no asignan colisiones automáticamente a la vegetación y los adornos. El terreno del valle conserva sus colisiones existentes; si se construye otro nivel con estos atlas, configurar las colisiones de las piezas transitables o añadir geometría física separada.

Se conservan los recursos anteriores de 32/64 px. Esta preparación solo reutiliza sus PNG: no se generaron imágenes nuevas ni se gastaron créditos. No se crearon escenas adicionales.

Comprobación en Godot: 1081 piezas nuevas de una celda, tamaño de región 16 × 16 y conservación de las cinco fuentes anteriores. La copia del recurso previo a esta modificación está en `build/atlas16/valle_manual_antes.tres`.
