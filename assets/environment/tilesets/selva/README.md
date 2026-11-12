# Selva lateral · 64 px

Atlas transparente de 256 × 256 px con 16 piezas de 64 × 64 px: hierba tropical, helechos, flores, tierra oscura, piedras naturales y raíces. Se conserva el dibujo original generado, sin ampliación.

- `selva_64_v1.png`: atlas.
- `selva_64_v1.tres`: recurso TileSet, terreno **Suelo de selva**, conexiones por lados y colisiones sólidas de celda completa en la capa física 1.
- `docs/concepts/selva_guardianes/tileset_selva_muestra_v1.png`: captura de referencia.

Asignar el recurso a un `TileMapLayer` y pintar desde **Terrenos → Suelo de selva → Conectar**. Mantener filtro **Nearest / Vecino más cercano**. La vegetación es decorativa; las raíces dibujadas no añaden por sí solas una mecánica de trepar. El atlas no incluye pendientes ni conexiones diagonales.

Generado con SpriteCook, Nano Banana 2.1, `platformer`, `autotile-16-set`, 64 px, una variación. Coste: 12 créditos. Asset ID: `f3e59247-38cd-4df2-aec1-8061fd4a9e94`. Registrado en `spritecook-assets.json`.
