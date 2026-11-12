# Autotile del nivel 1: casillas de 32 px

`valle_autotile_32.png` es una reducción por vecino más cercano del atlas original de 64 px. El atlas mide 128 × 128 px y contiene 16 piezas de 32 × 32 px. `valle_autotile_32.tres` conserva las conexiones de terreno por lados. El nivel 1 usa ahora el conjunto unificado de 16 px de `valle_autotile_16/`.

Esta versión permanece como referencia. Para pintar en el nivel 1, usa el conjunto unificado de 16 px descrito en `../valle_autotile_16/README.md`.

Para pintar este recurso de 32 px en otra escena:

1. Asigna `valle_autotile_32.tres` a un `TileMapLayer` de otra escena.
2. En el panel inferior **TileMap**, entra en **Terrenos** y elige **Piedra musgosa del valle → Conectar**.
3. Dibuja con el botón izquierdo y borra con el derecho.

La pestaña **Tiles** sirve para colocar piezas concretas de forma manual; no recalcula las conexiones. Si los recuadros del panel inferior aún parecen grandes, reduce el zoom del panel con la rueda del ratón o sus controles de zoom. Eso solo cambia su tamaño en el editor.

El recurso de 32 px no tiene colisiones propias. Las pendientes irregulares necesitan retoques manuales porque este autotile solo conecta por lados.
