# Personajes y recursos visuales

Cada personaje tiene un perfil visual en `assets/characters/profiles/`. Las fichas `.tres` de `data/npcs/` enlazan esos aspectos con sus valores y diálogos.

Consulta `assets/characters/profiles/README.md` para agregar NPC y reemplazar sprites. El código conserva las primitivas geométricas como respaldo mientras los recursos actuales sean temporales.

## Protagonista editable

La escena independiente de Nahui esta en `scenes/characters/nahui.tscn`. Abrela directamente para ajustar su `Z Index`, el recurso `Visual Profile` o el nodo hijo `ColisionCuerpo` (forma y posicion) desde el Inspector. El nivel instancia esta escena y solo le asigna la posicion inicial, el controlador del nivel y la camara; la logica de movimiento y combate sigue en `scripts/player.gd`.

Dentro de `nahui.tscn`, el arbol `Presentacion/AnimatedSprite2D` contiene la hoja de animaciones que se ve en el editor. Selecciona `AnimatedSprite2D` y abre el recurso `Sprite Frames` para revisar `idle`, `walk`, `jump` y `attack`; la escena queda pausada en el primer cuadro de `idle` hasta ejecutar el juego.
