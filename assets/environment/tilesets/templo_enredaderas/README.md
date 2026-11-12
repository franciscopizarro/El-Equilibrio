# Templo con enredaderas · 64 px

Variante vegetal del templo ornamentado: piedra tallada con mosaicos de jade, raíces entre las juntas y enredaderas que descienden desde las cornisas. Atlas de 256 × 256 px con 16 piezas de 64 × 64 px, para plataformas laterales.

## Archivos

- `templo_enredaderas_64_v1.tres`: TileSet de Godot, terreno **Piedra con enredaderas**, conexiones por lados y colisiones sólidas de celda completa en la capa física 1.
- `templo_enredaderas_64_limpio_v1.png`: atlas utilizado por el recurso, con limpieza local de restos magenta en el borde exterior. Se retiraron 2240 píxeles contaminados, sin ampliar ni interpolar el dibujo.
- `templo_enredaderas_64_v1.png`: original descargado de SpriteCook, conservado y registrado en el manifiesto.
- `docs/concepts/templo_cinco_ecos/tileset_enredaderas_muestra_v1.png`: captura de la muestra.

Asignar el `.tres` a un `TileMapLayer` y pintar desde **Terrenos → Piedra con enredaderas → Conectar**. Usar filtro **Nearest / Vecino más cercano**. Se puede combinar con los adornos del conjunto `templo_64` en otra capa.

La vegetación forma parte del dibujo; no añade colisiones especiales ni superficies trepables automáticamente. El conjunto no incluye pendientes ni conexiones diagonales. Los archivos y las escenas jugables anteriores se conservan.

## Procedencia

Generado con SpriteCook, Nano Banana 2.1, perspectiva platformer, `autotile-16-set`, 64 px, una variación, usando el tileset ornamentado como guía de estilo. Coste: **12 créditos**. Asset ID: `fab8ea6f-d464-4d3e-91ef-44e3aa7c6a1c`, registrado con el hash del original en `spritecook-assets.json`.

Prompt: Ancient Mesoamerican carved golden limestone temple masonry overgrown with lush emerald climbing vines, broad little leaves, twisting jungle roots threaded through the block joints and long hanging tendrils along cornices. Keep jade-inlaid geometric stone carvings visible beneath the vegetation. Rich crisp 64-pixel pixel art, seamless repeating stone faces, clear readable walkable platform tops, darker green foliage on vertical walls, transparent empty space outside the stone silhouette.
