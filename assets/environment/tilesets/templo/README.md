# Piedra tallada del templo

Tileset lateral de pixel art generado con SpriteCook: bloques de piedra cálida, tallados geométricos, musgo en las cornisas y detalles de jade. Atlas transparente de 128 × 128 px dividido en 16 piezas de 32 × 32 px.

- `templo_piedra_v1.png`: atlas original, sin ampliaciones ni filtros.
- `templo_piedra_v1.tres`: recurso TileSet para Godot 4, con terreno **Piedra del templo**, conexiones por lados y colisiones sólidas de 32 × 32 px en la capa física 1.
- `docs/concepts/templo_cinco_ecos/tileset_piedra_muestra_v1.png`: captura de referencia con muros y plataformas.

Para pintar, crear un `TileMapLayer`, asignar el recurso `.tres`, seleccionar **Terrains / Terrenos → Piedra del templo → Connect / Conectar**. Usar filtro de textura **Nearest / Vecino más cercano** en la capa o su padre. La cuarta fila del atlas contiene bloques aislados y plataformas de una sola celda de alto.

El terreno conecta por arriba, derecha, abajo e izquierda. No incluye pendientes ni reglas de esquinas interiores diagonales. Las colisiones son rectángulos de celda completa; las pequeñas irregularidades de los bordes son decorativas. Para plataformas que se atraviesen desde abajo, duplicar el recurso y activar la colisión unidireccional en las piezas necesarias.

Este conjunto es la base estructural. Columnas ornamentales grandes, estatuas, vegetación, puertas y agua pueden añadirse como capas o sprites separados. Las seis escenas jugables todavía conservan sus gráficos provisionales.

Generación: SpriteCook `generate_tileset`, perspectiva `platformer`, conjunto `autotile-16-set`, 32 px, una variación. Se exportó la configuración nativa y se añadieron nombres y colisiones locales. Coste: 12 créditos.

Prompt: Ancient Mesoamerican temple masonry: weathered warm gray sandstone blocks, restrained geometric carvings, thin moss along the upper ledges, muted jade-green accents, crisp readable pixel art, clear bright walkable top edge and darker vertical stone faces.

Asset ID: `500e2eda-4c76-4dd8-9f10-93b8be74844c`. SHA-256, primeros 12 caracteres: `0dd476fd10a6`. Registrado en `spritecook-assets.json` en la raíz del proyecto.

## Pintura manual de 64 px

Abre `templo_manual_64.tscn` para trabajar en una escena de muestra vacía. Sus capas `Piedra` y `Decoracion` comparten `templo_manual_64.tres`, un TileSet sin reglas automáticas: selecciona **Tiles** en el panel inferior y pinta piezas directamente desde cada fuente. La fuente 0 es piedra en celdas de 64 × 64 px; la fuente 1 son adornos de 128 × 128 px, colocados en la capa de decoración. El origen de textura de los adornos ya está ajustado para apoyar las piezas sobre el suelo.

El TileSet conserva colisiones rectangulares para la piedra y deja los adornos sin colisión. Usa el filtro **Vecino más cercano / Nearest**.
