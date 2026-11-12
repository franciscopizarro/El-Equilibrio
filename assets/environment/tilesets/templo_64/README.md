# Templo ornamentado de 64 px

Segundo conjunto para el templo lateral: 16 piezas estructurales de **64 × 64 píxeles** y nueve adornos separados. Los bloques tienen el doble de resolución por lado que el conjunto anterior de 32 px y se generaron de nuevo, con más relieves y mosaicos. El atlas estructural mide 256 × 256 px.

## Usar en Godot

Asignar `templo_ornamentado_64_v1.tres` a un `TileMapLayer` y seleccionar **Terrenos → Piedra ornamentada 64 → Conectar**. El recurso incluye dos fuentes:

- **Fuente 0:** 16 bloques de piedra. Conexión automática por lados y colisiones rectangulares de celda completa, en la capa física 1.
- **Fuente 1, Adornos del templo:** nueve piezas decorativas sin colisión. Pintarlas en otra capa para superponerlas al terreno. Sus regiones son de 128 × 128 px y pueden ocupar visualmente dos celdas; el origen alinea la base con el suelo.

La captura de referencia está en `docs/concepts/templo_cinco_ecos/tileset_64_ornamentado_muestra_v1.png`.

Mantener el filtro **Vecino más cercano / Nearest**. El dibujo ornamental de la escalera es decorativo: añadir las colisiones y peldaños del recorrido al construir el nivel. La llama del brasero es una imagen fija.

## PNG y piezas

- `templo_ornamentado_64_limpio_v1.png`: atlas estructural usado por el recurso. Se retiraron 1591 píxeles de contaminación magenta conectados al exterior; se conserva el original.
- `templo_ornamentado_64_v1.png`: atlas original de SpriteCook, registrado en el manifiesto.
- `decoraciones_templo_64_v1.png`: lámina original de nueve objetos, 256 × 256 px.
- `decoraciones_atlas_128_v1.png`: adornos organizados en nueve celdas transparentes de 128 px. Los dibujos se recortaron y centraron sin ampliar ni interpolar sus píxeles; el espacio sobrante es transparente.
- `decoracion_*_v1.png`: cada objeto separado en un lienzo transparente de 128 × 128 px.

Orden de los adornos: columna, relieve de serpiente, puerta, altar, brasero, friso, escalera, columna rota y disco solar. Los relieves, el jade y el dorado son recursos de fantasía mesoamericana.

## Procedencia y comprobación

Se utilizó SpriteCook con Nano Banana 2.1. Coste total: **24 créditos**, 12 por el terreno y 12 por la lámina de adornos. Los IDs y hashes de los originales se añadieron a `spritecook-assets.json`. El atlas limpio es un derivado local del terreno, con SHA-256 inicial `7e7e800a4c1f`.

Las transparencias de los adornos se compararon sobre fondos oscuro y claro, conservando el recorte original. Se verificaron en Godot las 16 piezas de terreno, las nueve piezas decorativas, las conexiones, las colisiones y la escena guardada. El recurso de 32 px y las seis zonas jugables conservan sus archivos anteriores.

### Prompts

Terreno: Ornate Mesoamerican sacred temple stone masonry, richly carved stepped geometric friezes and feathered-serpent relief bands, aged golden limestone with jade mosaic inlays and restrained turquoise accents, thick decorated cornices with a little hanging moss, crisp intricate 64-pixel pixel art, continuous readable platform tops and seamless repeating stone faces.

Adornos: Nine ornate Mesoamerican temple environment decorations, separate complete sprites in a regular 3 by 3 grid. Row 1: tall carved stone column with jade inlay; square feathered-serpent face wall relief; carved stone doorway with a dark open arch. Row 2: golden-stone altar with glowing turquoise crystal; ornate brazier with amber flame; horizontal carved frieze with jade mosaic. Row 3: ceremonial stone stair segment; broken carved column with hanging moss; stone wall relief disk with a sun glyph. Each object fully inside its own cell with generous empty transparent spacing, no overlaps and no shared ground. Strict flat front-facing elevation for a 2D SIDE-SCROLLING platformer. Detailed crisp pixel art, approximately 128 pixels per object, consistent pixel scale, rich golden limestone, deep stone shadows, jade mosaic and turquoise glow, restrained moss, upper-left lighting. Richer decoration than plain blocks. No characters, text, labels, grid lines, backdrop or isometric view.
