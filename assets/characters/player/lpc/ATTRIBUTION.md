# Personaje del jugador: Universal LPC

Estas animaciones se generaron con el Universal LPC Spritesheet Character Generator usando las capas incluidas en `lpc_source.zip`. Las imágenes originales por capa están en `layers/`; las hojas compuestas que usa el juego están en `sheets/`. `credits.csv` y `lpc_source.zip` conservan los créditos y metadatos completos del generador.

## Atribución

Universal LPC character assets by the contributors listed in `credits.csv`, assembled with the [Universal LPC Spritesheet Character Generator](https://liberated-pixel-cup.github.io/Universal-LPC-Spritesheet-Character-Generator/). The selected components and their individual authors, source links, and licenses are recorded in `credits.csv` and `lpc_source.zip`.

Los componentes de esta combinación incluyen licencias OGA-BY 3.0, CC-BY-SA 3.0, GPL 3.0, CC-BY 4.0 y CC0, según el elemento; consulta los registros de cada archivo en `credits.csv`. Antes de distribuir el juego, conserva esta atribución y cumple las condiciones aplicables de cada licencia, incluidas las de atribución y compartir bajo la misma licencia cuando correspondan. El uso comercial no elimina esas obligaciones.

## Composición y uso

- `sheets/` contiene las hojas RGBA de 832 × 256 píxeles, con celdas de 64 × 64 y cuatro filas de dirección.
- `scripts/lpc_player_frames.gd` selecciona la fila lateral, detecta cuántas celdas utiliza cada secuencia y crea los recursos `SpriteFrames` al iniciar.
- `tools/compose_lpc_player_assets.ps1` permite recomponer las hojas desde el ZIP original y `credits.csv`.
- El dibujo se escala y se ancla desde `player.gd` y el Inspector. La cápsula de colisión se mantiene independiente.
