# TileSet unificado del nivel 1 · 16 px

`valle_unificado_16.tres` reúne las fuentes manuales del valle, ruinas, templo, selva y estatuas junto con cinco atlas automáticos. Son 16 fuentes en cuadrícula de 16 × 16 px. Las versiones automáticas reducidas usan vecino más cercano; no se generó arte nuevo ni se gastaron créditos.

Hay cinco terrenos automáticos con conexiones por lados: **Piedra musgosa del valle**, **Suelo de selva**, **Piedra del templo**, **Piedra ornamentada** y **Templo con enredaderas**. Los cuatro últimos reutilizan los atlas automáticos existentes, reducidos a 16 px con vecino más cercano; cada uno conserva sus propias conexiones. Los demás atlas siguen disponibles como fuentes manuales. Los atlas de arte de escena `atlas_terreno_natural_corrupto.png` y `atlas_cuatro_reinos.png` contienen composiciones sin cuadrícula de 16 px.

En `res://scenes/levels/nivel_1.tscn`, abre `Escenario/TerrenoValle/PinturaAutotileValle`. En el panel **TileMap → Terrenos → Piedra musgosa del valle → Conectar**, pinta el suelo y deja que Godot elija bordes y extremos. Para las demás fuentes, usa **Tiles** y elige la textura correspondiente. La capa automática comienza vacía para no alterar la pintura existente. Las otras tres capas usan el mismo TileSet y conservaron sus 21.051 celdas; las colisiones del suelo siguen en los perfiles del valle.
